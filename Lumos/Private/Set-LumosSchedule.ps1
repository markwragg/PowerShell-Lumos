Function Set-LumosSchedule {
    <#
        .SYNOPSIS
            Schedules Lumos on macOS or Linux, and saves the details so they can be read back later.

        .PARAMETER Schedule
            The schedule to use, with these properties:
            Sunrise/Sunset       - the times to switch at, as HH:mm:ss.
            Source               - where those times came from, e.g. 'Location'.
            LumosArgument        - any other Invoke-Lumos arguments.
            MaintenanceDay/Time  - when to update the times each week. Empty if they never need to be.
            MaintenanceArgument  - any Update-LumosScheduledTask arguments.

        .PARAMETER ExcludeMaintenance
            Leave the maintenance job alone. Needed when it's the maintenance job that is making the change,
            since replacing it would stop it part way through.

        .EXAMPLE
            Set-LumosSchedule -Schedule $Schedule
    #>
    [CmdletBinding(SupportsShouldProcess)]
    Param(
        [Parameter(Mandatory)]
        $Schedule,

        [switch]
        $ExcludeMaintenance,

        [string]
        $Path = (Get-LumosUserDataPath -FileName 'Lumos.schedule.json')
    )

    if (-not $PSCmdlet.ShouldProcess('Lumos schedule', 'Set')) { return }

    $ModulePath = [System.Management.Automation.Language.CodeGeneration]::EscapeSingleQuotedStringContent((Get-LumosImportPath))
    $ImportCommand = "Import-Module '$ModulePath' -Force; "

    $Sunrise = [datetime]$Schedule.Sunrise
    $Sunset = [datetime]$Schedule.Sunset
    $ScheduleArgument = Get-LumosScheduleArgument -Sunrise $Sunrise -Sunset $Sunset

    $LumosJob = @{
        Name        = 'Lumos'
        Description = 'Switch between the light and dark themes at sunrise and sunset'
        Command     = "${ImportCommand}Invoke-Lumos -Auto $ScheduleArgument$($Schedule.LumosArgument)"
        Time        = @{ Hour = $Sunrise.Hour; Minute = $Sunrise.Minute }, @{ Hour = $Sunset.Hour; Minute = $Sunset.Minute }
        RunAtLoad   = $true
    }
    Register-ScheduleJob @LumosJob

    if (-not $ExcludeMaintenance) {
        if ($Schedule.MaintenanceTime) {
            $MaintenanceTime = [datetime]$Schedule.MaintenanceTime

            $MaintenanceJob = @{
                Name        = 'Lumos-Maintenance'
                Description = 'Keep the times Lumos switches theme in line with sunrise and sunset'
                Command     = "${ImportCommand}Update-LumosScheduledTask$($Schedule.MaintenanceArgument)"
                Time        = @{ Weekday = [int]$Schedule.MaintenanceDay; Hour = $MaintenanceTime.Hour; Minute = $MaintenanceTime.Minute }
            }
            Register-ScheduleJob @MaintenanceJob
        }
        elseif (Test-Path -LiteralPath (Get-ScheduleFilePath -Name 'Lumos-Maintenance' | Select-Object -Last 1)) {
            # Left over from an earlier schedule. It would replace these fixed times with calculated ones.
            Unregister-ScheduleJob -Name 'Lumos-Maintenance'
        }
    }

    $Schedule | ConvertTo-Json | Set-Content -LiteralPath $Path
}
