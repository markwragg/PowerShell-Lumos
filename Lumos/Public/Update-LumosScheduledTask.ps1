Function Update-LumosScheduledTask {
    <#
        .SYNOPSIS
            Updates the "Lumos" scheduled task's sunrise/sunset trigger times to match today.

        .DESCRIPTION
            Recomputes the current sunrise/sunset for the local user and updates the "Lumos" scheduled task's
            two daily triggers to match, so they stay aligned with sunrise/sunset as they drift through the
            year. The times passed to Invoke-Lumos in the task's action are updated to match. Everything else
            about the task is kept as it is. If the new times can't be determined, the task is left unchanged.

            This is intended to be run automatically, once weekly, by the "Lumos-Maintenance" scheduled task
            that Register-LumosScheduledTask creates alongside the "Lumos" task itself - not normally called
            directly. It's registered as a separate task, run at a time unlikely to overlap with "Lumos"
            actually running, because Windows Task Scheduler won't let a task modify its own definition while
            it's the active running instance.

        .PARAMETER FromNightLight
            Use the times Windows' own Night Light feature is currently configured with, instead of calculating
            sunrise/sunset for your location (Windows only).

        .PARAMETER SunriseOffset
            The number of minutes to move the calculated sunrise by. Defaults to the value saved with
            Set-LumosDefault -SunriseOffset, if any. Has no effect with -FromNightLight.

        .PARAMETER SunsetOffset
            The number of minutes to move the calculated sunset by. Defaults to the value saved with
            Set-LumosDefault -SunsetOffset, if any. Has no effect with -FromNightLight.

        .EXAMPLE
            Update-LumosScheduledTask

            Updates the "Lumos" scheduled task's triggers to today's sunrise/sunset for the current location.
    #>
    [CmdletBinding(SupportsShouldProcess)]
    Param(
        [switch]
        $FromNightLight,

        [ValidateRange(-720, 720)]
        [int]
        $SunriseOffset = (Get-LumosDefaultValue -Name 'SunriseOffset' -Value 0),

        [ValidateRange(-720, 720)]
        [int]
        $SunsetOffset = (Get-LumosDefaultValue -Name 'SunsetOffset' -Value 0)
    )

    $IsUnix = $IsMacOS -or $IsLinux

    if ($IsUnix -and $FromNightLight) {
        throw '-FromNightLight is only supported on Windows.'
    }

    $LumosTask = if ($IsUnix) { Get-LumosSchedule } else { Get-ScheduledTask -TaskName 'Lumos' -ErrorAction SilentlyContinue }

    if (-not $LumosTask) {
        Write-Warning "No 'Lumos' scheduled task was found. Run Register-LumosScheduledTask first."
        return
    }

    if ($FromNightLight) {
        $DayLight = Get-NightLightSchedule
    }
    else {
        $UserLocation = Get-UserLocation

        if (-not $UserLocation) {
            Write-Error 'Could not get sunrise/sunset data for the current user.'
            return
        }

        $DayLight = Get-LocalDaylight -Latitude $UserLocation.Latitude -Longitude $UserLocation.Longitude |
            Add-DaylightOffset -SunriseOffset $SunriseOffset -SunsetOffset $SunsetOffset
    }

    if (-not $DayLight.Sunrise -or -not $DayLight.Sunset) {
        Write-Warning "There is no sunrise and sunset today to update the 'Lumos' scheduled task with, so it has been left unchanged."
        return
    }

    if ($IsUnix) {
        # launchd can only start things on the minute
        $LumosTask.Sunrise = $DayLight.Sunrise.ToString('HH:mm:00', [cultureinfo]::InvariantCulture)
        $LumosTask.Sunset = $DayLight.Sunset.ToString('HH:mm:00', [cultureinfo]::InvariantCulture)

        if ($PSCmdlet.ShouldProcess('Lumos scheduled task', 'Update sunrise/sunset times')) {
            Set-LumosSchedule -Schedule $LumosTask -ExcludeMaintenance -Confirm:$false
        }

        return
    }

    $SunriseTrigger = New-ScheduledTaskTrigger -Daily -At $DayLight.Sunrise | ConvertTo-LocalTimeTrigger
    $SunsetTrigger = New-ScheduledTaskTrigger -Daily -At $DayLight.Sunset | ConvertTo-LocalTimeTrigger

    # The action carries the same times as the triggers, so both have to change together
    $ScheduleArgument = Get-LumosScheduleArgument -Sunrise $DayLight.Sunrise -Sunset $DayLight.Sunset
    $SchedulePattern = "-Sunrise '[^']*' -Sunset '[^']*'"

    foreach ($Action in $LumosTask.Actions) {
        if ($Action.Arguments -match $SchedulePattern) {
            $Action.Arguments = $Action.Arguments -replace $SchedulePattern, $ScheduleArgument
        }
        else {
            Write-Warning "The 'Lumos' scheduled task was registered by an older version of Lumos. Re-run Register-LumosScheduledTask to make sure it always applies the right theme."
        }
    }

    $Description = @{}
    if ($LumosTask.Description) { $Description.Description = $LumosTask.Description }

    $NewTaskDefinition = New-ScheduledTask @Description -Action $LumosTask.Actions -Principal $LumosTask.Principal `
        -Settings $LumosTask.Settings -Trigger @($SunriseTrigger, $SunsetTrigger) -ErrorAction Stop

    if ($PSCmdlet.ShouldProcess('Lumos scheduled task', 'Update sunrise/sunset times')) {
        # -Force replaces the task in a single step. Unregistering it first would lose it if this then failed.
        Register-ScheduledTask -TaskName 'Lumos' -InputObject $NewTaskDefinition -Force | Out-Null
    }
}
