Function Register-LumosScheduledTask {
    <#
        .SYNOPSIS
            Schedules Lumos to switch the theme automatically at sunrise and sunset.

         .DESCRIPTION
            Use this cmdlet to register a "Lumos" scheduled task that runs Invoke-Lumos (with your
            specified parameters) twice daily, at the current sunrise and sunset for your location.

            Since sunrise/sunset drift through the year, this also registers a second "Lumos-Maintenance" task
            that runs once weekly, at solar noon (the point furthest from both sunrise and sunset) on whichever
            day of the week this cmdlet was run, and whose only job is to recompute the current sunrise/sunset
            and update the "Lumos" task's trigger times to match via Update-LumosScheduledTask - weekly is
            frequent enough to keep the triggers close to sunrise/sunset without needing daily API calls to
            determine location and daylight times.

            If you'd rather not rely on the automatic sunrise/sunset lookup (or don't want Lumos calling out to
            it at all), specify -Sunrise and -Sunset yourself to use fixed daily trigger times instead, or use
            -FromNightLight to reuse whichever schedule Windows' own Night Light feature is currently
            configured with. Fixed times don't need to be kept current with the season, so the
            "Lumos-Maintenance" task is only registered for -FromNightLight if Night Light is set to "Sunset to
            sunrise" - otherwise, re-run this cmdlet if the schedule you're reusing later changes. If a "Lumos-Maintenance" task was
            already registered from a previous run (e.g. you're switching from the automatic lookup to a fixed
            schedule), it's removed, since it would otherwise keep overwriting your fixed times weekly.

            On macOS the tasks are launchd agents, and on Linux they are systemd user timers. They catch up on a
            switch that was missed while the computer was asleep or turned off, as the Windows tasks do. On macOS
            that means Lumos also runs when you log in and as soon as you run this cmdlet, at which point macOS
            asks you to let PowerShell control System Events.

            The tasks use any -OnSwitch script block saved with Set-LumosDefault.

            Both tasks run as the current user at standard (non-elevated) privilege - Lumos only ever changes
            current-user settings, so no administrator rights are required.

            Returns the registered scheduled task(s), displayed with their schedule source and a summary of
            the times that were registered (e.g. to verify -FromNightLight or the automatic sunrise/sunset
            lookup picked up what you expected) - the full underlying task, including its Triggers, is still
            there to inspect if you need more detail.

        .PARAMETER Sunrise
            Specify a fixed daily time to switch to the Light theme, instead of automatically looking up the
            current sunrise for your location. Must be specified together with -Sunset. Since this time won't
            need to stay current with the season, the "Lumos-Maintenance" task is not registered.

        .PARAMETER Sunset
            Specify a fixed daily time to switch to the Dark theme, instead of automatically looking up the
            current sunset for your location. Must be specified together with -Sunrise. Since this time won't
            need to stay current with the season, the "Lumos-Maintenance" task is not registered.

        .PARAMETER FromNightLight
            Use whichever schedule Windows' own Night Light feature (Settings > System > Display > Night light)
            is currently configured with, instead of automatically looking up sunrise/sunset for your location.
            Cannot be combined with -Sunrise/-Sunset. If Night Light is set to "Sunset to sunrise", the
            "Lumos-Maintenance" task re-reads its times weekly, since they change with the season. If it uses
            "Set hours", that task is not registered - re-run this cmdlet if you later change those hours.
            Windows only.

        .PARAMETER SunriseOffset
            The number of minutes to move the calculated sunrise by: negative for earlier, positive for later.
            Cannot be combined with -Sunrise/-Sunset or -FromNightLight. Defaults to the value saved with
            Set-LumosDefault -SunriseOffset, if any.

        .PARAMETER SunsetOffset
            The number of minutes to move the calculated sunset by: negative for earlier, positive for later.
            Cannot be combined with -Sunrise/-Sunset or -FromNightLight. Defaults to the value saved with
            Set-LumosDefault -SunsetOffset, if any.

        .PARAMETER ExcludeSystem
            Exclude changing the System theme when switching to Dark/Light (Windows only) when the task runs.

        .PARAMETER RestartExplorer
            Restart Explorer to apply the System theme change to the taskbar when the task runs, instead of the
            default of broadcasting a WM_SETTINGCHANGE message (Windows only).

        .PARAMETER IncludeOfficeProPlus
            Include changing the theme of Microsoft Office to Dark/Light (Windows only) when the task runs.

        .PARAMETER ExcludeApps
            Exclude changing the Applications (where supported) theme when switching to Dark/Light (Windows only) when the task runs.

        .PARAMETER DarkWallpaper
            Specify a path to use to modify the Desktop Wallpaper to when the task runs and switches to the Dark theme.

        .PARAMETER LightWallpaper
            Specify a path to use to modify the Desktop Wallpaper to when the task runs and switches to the Light theme.

        .EXAMPLE
            Register-LumosScheduledTask -ExcludeApps -DarkWallpaper C:\Temp\dark.png -LightWallpaper C:\Temp\light.png

            Creates scheduled tasks that switch just the OS theme to dark or light at the current local sunrise
            and sunset, along with the specified light or dark wallpaper, keeping the trigger times themselves
            up to date with sunrise/sunset as they change through the year.

        .EXAMPLE
            Register-LumosScheduledTask -Sunrise '07:00' -Sunset '19:00'

            Creates a "Lumos" scheduled task that switches to the Light theme at 07:00 and the Dark theme at
            19:00 every day, without looking up your location or registering a "Lumos-Maintenance" task.

        .EXAMPLE
            Register-LumosScheduledTask -SunsetOffset -30

            Switches to the Light theme at sunrise, and to the Dark theme 30 minutes before sunset.

        .EXAMPLE
            Register-LumosScheduledTask -FromNightLight

            Creates a "Lumos" scheduled task using whichever schedule Windows' own Night Light feature is
            currently configured with, without looking up your location.
    #>
    [cmdletbinding()]
    Param(
        [datetime]
        $Sunrise,

        [datetime]
        $Sunset,

        [switch]
        $FromNightLight,

        [ValidateRange(-720, 720)]
        [int]
        $SunriseOffset = (Get-LumosDefaultValue -Name 'SunriseOffset' -Value 0),

        [ValidateRange(-720, 720)]
        [int]
        $SunsetOffset = (Get-LumosDefaultValue -Name 'SunsetOffset' -Value 0),

        [switch]
        $ExcludeSystem,

        [switch]
        $RestartExplorer,

        [switch]
        $ExcludeApps,

        [switch]
        $IncludeOfficeProPlus,

        [string]
        $DarkWallpaper,

        [string]
        $LightWallpaper
    )

    $IsUnix = $IsMacOS -or $IsLinux

    if ($IsUnix) {
        foreach ($Name in 'FromNightLight', 'ExcludeSystem', 'RestartExplorer', 'ExcludeApps', 'IncludeOfficeProPlus') {
            if (Get-Variable -Name $Name -ValueOnly) { throw "-$Name is only supported on Windows." }
        }

        if ($IsMacOS -and $PSVersionTable.PSVersion -lt [version]'7.3') {
            throw 'Lumos requires PowerShell 7.3 or later on MacOS.'
        }

        if ($IsLinux -and -not (Get-Command -Name 'systemctl' -ErrorAction SilentlyContinue)) {
            throw 'Lumos uses systemd to schedule tasks on Linux, which was not found on this system. You can still run Invoke-Lumos -Auto from another scheduler, such as cron.'
        }
    }

    if (($Sunrise -and -not $Sunset) -or ($Sunset -and -not $Sunrise)) {
        throw '-Sunrise and -Sunset must both be specified together.'
    }

    if ($FromNightLight -and ($Sunrise -or $Sunset)) {
        throw '-FromNightLight cannot be combined with -Sunrise/-Sunset.'
    }

    $OffsetArgument = -join ('SunriseOffset', 'SunsetOffset' | Where-Object { $PSBoundParameters.ContainsKey($_) } | ForEach-Object { " -$_ $($PSBoundParameters[$_])" })

    if ($OffsetArgument -and ($FromNightLight -or $Sunrise)) {
        throw '-SunriseOffset and -SunsetOffset cannot be combined with -FromNightLight or -Sunrise/-Sunset.'
    }

    # Resolved before anything is registered. -Sunrise/-Sunset are used as-is, skipping the location lookup.
    if ($FromNightLight) {
        $DayLight = Get-NightLightSchedule
        $ScheduleSource = 'Night Light'
    }
    elseif ($Sunrise) {
        $DayLight = [pscustomobject]@{ Sunrise = $Sunrise; Sunset = $Sunset }
        $ScheduleSource = 'Custom'
    }
    else {
        $UserLocation = Get-UserLocation

        if (-not $UserLocation) {
            throw 'Could not get sunrise/sunset data for the current user.'
        }

        $DayLight = Get-LocalDaylight -Latitude $UserLocation.Latitude -Longitude $UserLocation.Longitude |
            Add-DaylightOffset -SunriseOffset $SunriseOffset -SunsetOffset $SunsetOffset
        $ScheduleSource = 'Location'

        if ($DayLight.Polar) {
            throw 'The sun does not both rise and set at your location today. Use -Sunrise and -Sunset to specify fixed times instead.'
        }
    }

    # Times that follow the season need the weekly "Lumos-Maintenance" task to keep them current
    $NeedsMaintenance = $ScheduleSource -eq 'Location' -or $DayLight.Mode -eq 'SunsetToSunrise'

    $SwitchArgument = ''

    if ($ExcludeSystem) {
        $SwitchArgument += " -ExcludeSystem"
    }
    if ($RestartExplorer) {
        $SwitchArgument += " -RestartExplorer"
    }
    if ($ExcludeApps) {
        $SwitchArgument += " -ExcludeApps"
    }
    if ($IncludeOfficeProPlus) {
        $SwitchArgument += " -IncludeOfficeProPlus"
    }
    if ($LightWallpaper) {
        $LightWallpaper = [System.Management.Automation.Language.CodeGeneration]::EscapeSingleQuotedStringContent((Resolve-WallpaperPath -Path $LightWallpaper))
        $SwitchArgument += " -LightWallpaper '$LightWallpaper'"
    }
    if ($DarkWallpaper) {
        $DarkWallpaper = [System.Management.Automation.Language.CodeGeneration]::EscapeSingleQuotedStringContent((Resolve-WallpaperPath -Path $DarkWallpaper))
        $SwitchArgument += " -DarkWallpaper '$DarkWallpaper'"
    }

    # The maintenance task runs weekly (on whichever day this cmdlet happens to be run) at solar noon: the point
    # in the day furthest from both sunrise and sunset, to minimize any chance of Update-LumosScheduledTask trying
    # to modify the "Lumos" task while it's running. Weekly is frequent enough to keep the times reasonably current.
    $SolarNoonSunset = if ($DayLight.Sunset -lt $DayLight.Sunrise) { $DayLight.Sunset.AddDays(1) } else { $DayLight.Sunset }
    $SolarNoon = $DayLight.Sunrise.AddSeconds(($SolarNoonSunset - $DayLight.Sunrise).TotalSeconds / 2)

    if ($IsUnix) {
        # launchd can only start things on the minute, so Invoke-Lumos has to be given whole minutes too. Otherwise
        # it would be started a few seconds early, and pick the theme that's about to end.
        $Culture = [cultureinfo]::InvariantCulture
        $MaintenanceTime = if ($NeedsMaintenance) { $SolarNoon.ToString('HH:mm:00', $Culture) }

        Set-LumosSchedule -Schedule ([pscustomobject]@{
                Sunrise             = $DayLight.Sunrise.ToString('HH:mm:00', $Culture)
                Sunset              = $DayLight.Sunset.ToString('HH:mm:00', $Culture)
                Source              = $ScheduleSource
                LumosArgument       = $SwitchArgument
                MaintenanceDay      = [int](Get-Date).DayOfWeek
                MaintenanceTime     = $MaintenanceTime
                MaintenanceArgument = $OffsetArgument
            })

        return Get-LumosScheduledTask
    }

    # Runs the task using whichever PowerShell edition is currently running this cmdlet, since that's the
    # edition Lumos is guaranteed to be installed under - PS Core and Windows PowerShell have separate
    # module paths, so hardcoding the other edition's executable would fail to find Invoke-Lumos. $PSHOME
    # is the home directory of the CURRENT session, so this resolves to an exact, unambiguous full path
    # rather than relying on whatever "powershell.exe"/"pwsh.exe" happens to resolve to on PATH - Task
    # Scheduler doesn't search PATH for a bare executable name the way an interactively typed command does.
    $PowerShellExe = if ($PSVersionTable.PSEdition -eq 'Core') {
        $PSHomeExe = Join-Path -Path $PSHOME -ChildPath 'pwsh.exe'

        # A Microsoft Store (MSIX) install of PowerShell lives in a folder that bakes in its exact version
        # (...\WindowsApps\Microsoft.PowerShell_7.6.6.0_...) and gets removed on update, unlike a
        # traditional installer's stable "Program Files\PowerShell\7" - so a task registered against that
        # exact $PSHOME path would stop working after the next Store update, since Task Scheduler just
        # launches whatever literal path it was given rather than re-resolving it on each run. Windows
        # keeps a stable app-execution-alias stub for it at this fixed, version-independent path instead -
        # prefer that one, but only in this specific case, so every other install method (including the
        # MSI installer's own stable path) is unaffected.
        $StableAliasExe = Join-Path -Path $env:LOCALAPPDATA -ChildPath 'Microsoft\WindowsApps\pwsh.exe'

        if ($PSHomeExe -like '*\WindowsApps\*' -and (Test-Path -Path $StableAliasExe)) {
            $StableAliasExe
        }
        else {
            $PSHomeExe
        }
    }
    else {
        Join-Path -Path $PSHOME -ChildPath 'powershell.exe'
    }

    # -WindowStyle Hidden keeps the task running silently in the background with no visible console window.
    $ArgumentDefaults = '-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden'

    # -NoProfile means the task's fresh PowerShell process has to discover Lumos via module auto-loading,
    # which depends on $env:PSModulePath being set up the same way in that process as it is interactively -
    # not guaranteed for a process spawned by Task Scheduler rather than typed at a prompt. Importing from
    # the already-loaded module's own location sidesteps auto-loading entirely.
    $ModulePath = [System.Management.Automation.Language.CodeGeneration]::EscapeSingleQuotedStringContent((Get-LumosImportPath))
    $ImportModuleCommand = "Import-Module '$ModulePath' -Force; "

    # -Auto makes Invoke-Lumos decide Dark vs Light from the time each time the task fires, rather than
    # toggling - needed since both triggers below run this exact same action, and toggling would desync from
    # reality if a run is ever missed or run out of order. It's given the same times as the triggers, because
    # working them out again could put sunrise just after the trigger that fired for it, and so pick the wrong
    # theme until the next trigger.
    $ScheduleArgument = Get-LumosScheduleArgument -Sunrise $DayLight.Sunrise -Sunset $DayLight.Sunset
    $LumosArgument = "$ArgumentDefaults -Command ${ImportModuleCommand}Invoke-Lumos -Auto $ScheduleArgument$SwitchArgument"

    $LumosAction = New-ScheduledTaskAction -Execute $PowerShellExe -Argument $LumosArgument
    $Principal = New-ScheduledTaskPrincipal -UserId $env:USERNAME -LogonType Interactive
    $TaskSettings = New-ScheduledTaskSettingsSet -StartWhenAvailable -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries

    $SunriseTrigger = New-ScheduledTaskTrigger -Daily -At $DayLight.Sunrise | ConvertTo-LocalTimeTrigger
    $SunsetTrigger = New-ScheduledTaskTrigger -Daily -At $DayLight.Sunset | ConvertTo-LocalTimeTrigger

    # Get-LumosScheduledTask reads the source back from here
    $Description = "Switches between the light and dark themes. Schedule source: $ScheduleSource."

    $LumosTask = New-ScheduledTask -Description $Description -Action $LumosAction -Principal $Principal -Settings $TaskSettings -Trigger @($SunriseTrigger, $SunsetTrigger) |
        Register-ScheduledTask -TaskName 'Lumos' -Force

    # Inserting a custom type name (rather than replacing it) lets the Lumos.Format.ps1xml view below add a
    # Source/Schedule summary to how this displays, without losing anything Register-ScheduledTask's own
    # MSFT_ScheduledTask type gives it (e.g. so Unregister-ScheduledTask -InputObject $task still works).
    $LumosTask.PSObject.TypeNames.Insert(0, 'Lumos.ScheduledTask')
    Add-Member -InputObject $LumosTask -NotePropertyName 'ScheduleSource' -NotePropertyValue $ScheduleSource
    Add-Member -InputObject $LumosTask -NotePropertyName 'Schedule' -NotePropertyValue (
        "Light $($DayLight.Sunrise.ToString('HH:mm')), Dark $($DayLight.Sunset.ToString('HH:mm'))"
    )

    if (-not $NeedsMaintenance) {
        # A fixed schedule doesn't need weekly upkeep - remove any "Lumos-Maintenance" task left over from a
        # previous registration with the automatic lookup, since it would otherwise keep overwriting these
        # fixed trigger times with a freshly looked-up sunrise/sunset every week.
        if (Get-ScheduledTask -TaskName 'Lumos-Maintenance' -ErrorAction SilentlyContinue) {
            Write-Verbose 'Removing existing Lumos-Maintenance task, since it is not needed for a fixed schedule..'
            Unregister-ScheduledTask -TaskName 'Lumos-Maintenance' -Confirm:$false
        }

        return $LumosTask
    }

    $MaintenanceArgument = "$ArgumentDefaults -Command ${ImportModuleCommand}Update-LumosScheduledTask"
    if ($FromNightLight) { $MaintenanceArgument = $MaintenanceArgument + ' -FromNightLight' }
    $MaintenanceArgument = $MaintenanceArgument + $OffsetArgument
    $MaintenanceAction = New-ScheduledTaskAction -Execute $PowerShellExe -Argument $MaintenanceArgument
    $MaintenancePrincipal = New-ScheduledTaskPrincipal -UserId $env:USERNAME -LogonType Interactive
    $MaintenanceSettings = New-ScheduledTaskSettingsSet -StartWhenAvailable -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries

    $MaintenanceTrigger = New-ScheduledTaskTrigger -Weekly -DaysOfWeek (Get-Date).DayOfWeek -At $SolarNoon | ConvertTo-LocalTimeTrigger

    $MaintenanceTask = New-ScheduledTask -Action $MaintenanceAction -Principal $MaintenancePrincipal -Settings $MaintenanceSettings -Trigger $MaintenanceTrigger |
        Register-ScheduledTask -TaskName 'Lumos-Maintenance' -Force

    $MaintenanceTask.PSObject.TypeNames.Insert(0, 'Lumos.ScheduledTask')
    Add-Member -InputObject $MaintenanceTask -NotePropertyName 'ScheduleSource' -NotePropertyValue $ScheduleSource
    Add-Member -InputObject $MaintenanceTask -NotePropertyName 'Schedule' -NotePropertyValue (
        "Weekly $((Get-Date).DayOfWeek) $($SolarNoon.ToString('HH:mm'))"
    )

    $LumosTask, $MaintenanceTask
}
