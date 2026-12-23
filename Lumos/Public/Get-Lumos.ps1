Function Get-Lumos {
    <#
        .SYNOPSIS
            Gets the current theme, and when Lumos will next switch it.

        .DESCRIPTION
            Returns the current theme, the sunrise and sunset times in use, and the location they are for. If
            Lumos has been scheduled with Register-LumosScheduledTask, it also returns when the theme will next
            change and what to.

            Without a schedule the times are calculated for your location, including any offsets saved with
            Set-LumosDefault, and there is no next switch. If you haven't saved your location, it is looked up
            from your public IP address.

        .EXAMPLE
            Get-Lumos

            Theme          : Light
            AppsTheme      : Light
            Scheduled      : True
            ScheduleSource : Location
            NextSwitch     : 23/12/2026 15:58:45
            NextTheme      : Dark
            Sunrise        : 23/12/2026 08:06:48
            Sunset         : 23/12/2026 15:58:45
            Latitude       : 51.5074
            Longitude      : -0.1278
            LocationSource : Saved
    #>
    [CmdletBinding()]
    Param()

    $Task = Get-LumosScheduledTask | Where-Object { $_.TaskName -eq 'Lumos' -and "$($_.State)" -ne 'Disabled' }

    $Location = $null
    $DayLight = $null

    # Times that came from anywhere else don't depend on the location
    if (-not $Task -or $Task.ScheduleSource -eq 'Location') {
        try {
            $Location = Get-UserLocation
        }
        catch {
            Write-Warning "Could not look up your location: $_"
        }
    }

    if ($Task) {
        $Today = (Get-Date).Date
        $DayLight = [pscustomobject]@{ Sunrise = $Today + $Task.Sunrise.TimeOfDay; Sunset = $Today + $Task.Sunset.TimeOfDay }
        $NextSwitch = Get-NextSwitch -Sunrise $Task.Sunrise -Sunset $Task.Sunset
    }
    else {
        $NextSwitch = $null

        if ($Location) {
            $Offset = @{
                SunriseOffset = Get-LumosDefaultValue -Name 'SunriseOffset' -Value 0
                SunsetOffset  = Get-LumosDefaultValue -Name 'SunsetOffset' -Value 0
            }
            $DayLight = Get-LocalDaylight -Latitude $Location.Latitude -Longitude $Location.Longitude | Add-DaylightOffset @Offset
        }
    }

    [pscustomobject]@{
        Theme          = Get-LumosTheme
        AppsTheme      = Get-LumosTheme -Apps
        Scheduled      = [bool]$Task
        ScheduleSource = $Task.ScheduleSource
        NextSwitch     = $NextSwitch.Time
        NextTheme      = $NextSwitch.Theme
        Sunrise        = $DayLight.Sunrise
        Sunset         = $DayLight.Sunset
        Latitude       = $Location.Latitude
        Longitude      = $Location.Longitude
        LocationSource = $Location.Source
    }
}
