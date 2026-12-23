Function Get-LumosScheduledTask {
    <#
        .SYNOPSIS
            Gets the scheduled tasks created by Register-LumosScheduledTask.

        .DESCRIPTION
            Returns the "Lumos" task that switches the theme, and the "Lumos-Maintenance" task that keeps its
            times current (if the schedule needs one), with where the times came from and a summary of when each
            one runs. Returns nothing if Lumos hasn't been scheduled.

            On Windows these are the full Task Scheduler tasks, so they can be piped to cmdlets such as
            Disable-ScheduledTask or Get-ScheduledTaskInfo. On macOS and Linux, Path is the launchd or systemd
            file that defines each one.

        .EXAMPLE
            Get-LumosScheduledTask

            Returns the Lumos scheduled tasks, if there are any.
    #>
    [CmdletBinding()]
    Param()

    if ($IsMacOS -or $IsLinux) {
        $Schedule = Get-LumosSchedule
        if (-not $Schedule) { return }

        $Names = @('Lumos')
        if ($Schedule.MaintenanceTime) { $Names += 'Lumos-Maintenance' }

        foreach ($Name in $Names) {
            $Path = Get-ScheduleFilePath -Name $Name | Select-Object -Last 1

            $IsActive = if ($IsMacOS) {
                Invoke-LaunchCtl -Action 'print' -Label ([System.IO.Path]::GetFileNameWithoutExtension($Path))
            }
            else {
                Invoke-SystemCtl -Arguments 'is-active', (Split-Path $Path -Leaf)
            }

            $Task = [ordered]@{
                PSTypeName     = 'Lumos.ScheduledTask'
                TaskName       = $Name
                ScheduleSource = $Schedule.Source
                Schedule       = if ($Name -eq 'Lumos') {
                    "Light $($Schedule.Sunrise.Substring(0, 5)), Dark $($Schedule.Sunset.Substring(0, 5))"
                }
                else {
                    "Weekly $([DayOfWeek]$Schedule.MaintenanceDay) $($Schedule.MaintenanceTime.Substring(0, 5))"
                }
                State          = if ($IsActive) { 'Ready' } else { 'Disabled' }
                Path           = $Path
            }

            if ($Name -eq 'Lumos') {
                $Task.Sunrise = [datetime]$Schedule.Sunrise
                $Task.Sunset = [datetime]$Schedule.Sunset
            }

            [pscustomobject]$Task
        }

        return
    }

    $LumosTask = Get-ScheduledTask -TaskName 'Lumos' -ErrorAction SilentlyContinue
    $MaintenanceTask = Get-ScheduledTask -TaskName 'Lumos-Maintenance' -ErrorAction SilentlyContinue

    # Tasks registered by Lumos 4.4 or earlier don't say where their times came from. Night Light's "Set hours"
    # can't be told apart from times specified by hand for those.
    $Source = if ("$($LumosTask.Description)" -match 'Schedule source: ([^.]+)\.') { $Matches[1] }
    elseif ($MaintenanceTask.Actions.Arguments -match '-FromNightLight') { 'Night Light' }
    elseif ($MaintenanceTask) { 'Location' }
    else { 'Custom' }

    if ($LumosTask) {
        $Times = if ("$($LumosTask.Actions.Arguments)" -match "-Sunrise '([^']*)' -Sunset '([^']*)'") {
            $Matches[1], $Matches[2]
        }
        else {
            # Registered by Lumos 4.3 or earlier
            $LumosTask.Triggers.StartBoundary
        }
        $Sunrise, $Sunset = $Times | ForEach-Object { [datetime]$_ }

        $LumosTask.PSObject.TypeNames.Insert(0, 'Lumos.ScheduledTask')
        $LumosTask | Add-Member -PassThru -NotePropertyMembers @{
            ScheduleSource = $Source
            Schedule       = "Light $($Sunrise.ToString('HH:mm')), Dark $($Sunset.ToString('HH:mm'))"
            Sunrise        = $Sunrise
            Sunset         = $Sunset
        }
    }

    if ($MaintenanceTask) {
        $Trigger = @($MaintenanceTask.Triggers)[0]

        # Task Scheduler stores the days as flags, starting with 1 for Sunday
        $Days = 0..6 | Where-Object { $Trigger.DaysOfWeek -band (1 -shl $_) } | ForEach-Object { [DayOfWeek]$_ }

        $MaintenanceTask.PSObject.TypeNames.Insert(0, 'Lumos.ScheduledTask')
        $MaintenanceTask | Add-Member -PassThru -NotePropertyMembers @{
            ScheduleSource = $Source
            Schedule       = "Weekly $($Days -join ', ') $(([datetime]$Trigger.StartBoundary).ToString('HH:mm'))"
        }
    }
}
