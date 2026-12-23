Function Invoke-Lumos {
    <#
        .SYNOPSIS
            Sets the Windows, Mac or Linux (GNOME or KDE) Theme to light or dark mode.

        .DESCRIPTION
            Use this cmdlet to change the theme on Windows 10/11, macOS or Linux (GNOME or KDE Plasma) to the
            light or dark theme, either as specified by parameters, automatically based on your location and
            whether it is currently before or after sunrise/sunset (-Auto), or (if none of those are
            specified) by toggling to whichever theme isn't currently active.

        .PARAMETER Mode
            Specify 'Dark', 'Light' or 'Auto' as a positional argument, as an alternative to the -Dark,
            -Light and -Auto switches (e.g. `Lumos Dark`).

        .PARAMETER Dark
            Switch to the Dark OS theme.

        .PARAMETER Light
            Switch to the Light OS theme.

        .PARAMETER Auto
            Switch to the Dark or Light OS theme automatically, based on your current location (as saved with
            Set-LumosDefault -Latitude/-Longitude, or else determined via your public IP address) and whether
            it is currently before or after sunrise/sunset there.
            Defaults to the value saved with Set-LumosDefault -Auto, if any.

        .PARAMETER Sunrise
            The time of day to use as sunrise when choosing the theme automatically, instead of calculating it
            for your location. Must be specified together with -Sunset, and implies -Auto.

        .PARAMETER Sunset
            The time of day to use as sunset when choosing the theme automatically, instead of calculating it
            for your location. Must be specified together with -Sunrise, and implies -Auto.

        .PARAMETER SunriseOffset
            The number of minutes to move the calculated sunrise by: negative for earlier, positive for later.
            Implies -Auto, and can't be combined with -Sunrise/-Sunset. Defaults to the value saved with
            Set-LumosDefault -SunriseOffset, if any.

        .PARAMETER SunsetOffset
            The number of minutes to move the calculated sunset by: negative for earlier, positive for later.
            Implies -Auto, and can't be combined with -Sunrise/-Sunset. Defaults to the value saved with
            Set-LumosDefault -SunsetOffset, if any.

        .PARAMETER ExcludeSystem
            Exclude changing the System theme when switching to Dark/Light (Windows only). Defaults to the
            value saved with Set-LumosDefault -ExcludeSystem, if any.

        .PARAMETER RestartExplorer
            Restart Explorer to apply the theme change (Windows only), instead of the default of broadcasting a
            WM_SETTINGCHANGE/WM_THEMECHANGED message. The broadcast normally updates the taskbar and any open
            File Explorer windows, so only use this if something still doesn't update on your system. Has no
            effect with -ExcludeSystem. Defaults to the value saved with Set-LumosDefault -RestartExplorer,
            if any.

        .PARAMETER IncludeOfficeProPlus
            Include changing the theme of Microsoft Office to Dark/Light (Windows only). Defaults to the
            value saved with Set-LumosDefault -IncludeOfficeProPlus, if any.

        .PARAMETER ExcludeApps
            Exclude changing the Applications (where supported) theme when switching to Dark/Light (Windows
            only). Defaults to the value saved with Set-LumosDefault -ExcludeApps, if any.

        .PARAMETER DarkWallpaper
            Specify a path to use to modify the Desktop Wallpaper to when switching to the Dark theme.
            Defaults to the value saved with Set-LumosDefault -DarkWallpaper, if any.

        .PARAMETER LightWallpaper
            Specify a path to use to modify the Desktop Wallpaper to when switching to the Light theme.
            Defaults to the value saved with Set-LumosDefault -LightWallpaper, if any.

        .PARAMETER OnSwitch
            A script block to run after the theme has been applied, for example to change the theme of an app
            that doesn't follow the OS. It is passed the name of the theme, 'Dark' or 'Light', and runs every
            time Lumos applies a theme, even if that theme was already active. Any output is only shown with
            -Verbose. Defaults to the script block saved with Set-LumosDefault -OnSwitch, if any. Use
            -OnSwitch {} to not run it this time.

        .PARAMETER PassThru
            Return an object with the theme that was applied, whether that was a change, and the wallpaper
            that was set, if any.

        .EXAMPLE
            Invoke-Lumos -Dark -DarkWallpaper ./dark-wallpaper.png

            Switches the OS theme to the Dark theme and specified Wallpaper.

        .EXAMPLE
            Invoke-Lumos -Light -LightWallpaper ./light-wallpaper.png

            Switches the OS theme to the Light theme and specified Wallpaper.

        .EXAMPLE
            Invoke-Lumos -Dark -ExcludeApps

            Switches the OS theme to Dark, but (on Windows only) does not change the theme of apps that support
            Dark/Light theme.

        .EXAMPLE
            Invoke-Lumos -Dark -RestartExplorer

            Switches the OS theme to Dark and restarts Explorer (Windows only) to apply the change to the
            taskbar, instead of the default of broadcasting a WM_SETTINGCHANGE message.

        .Example
            Invoke-Lumos -Auto

            Switches to either the Dark or Light theme, dependent on your current location and time of day.

        .Example
            Invoke-Lumos -Auto -Sunrise '07:00' -Sunset '19:00'

            Switches to the Light theme between 07:00 and 19:00, or the Dark theme at any other time.

        .Example
            Invoke-Lumos -Auto -SunsetOffset -30

            Switches to the Dark theme from 30 minutes before sunset until sunrise, or else to the Light theme.

        .Example
            Invoke-Lumos -Auto -WhatIf

            Shows which theme would be applied, without changing anything.

        .Example
            Invoke-Lumos -Dark -OnSwitch { param($Theme) "Switched to $Theme" | Add-Content ~/lumos.log }

            Switches the OS theme to Dark, then runs the script block with 'Dark' as its argument.

        .Example
            Invoke-Lumos

            Switches the current theme to its alternate, i.e. if it's Light it will switch to Dark and if
            Dark switch to Light.

        .Example
            Lumos Dark

            Switches the OS theme to Dark, using the 'lumos' alias and the positional -Mode parameter.
    #>
    [cmdletbinding(DefaultParameterSetName = 'Mode', SupportsShouldProcess)]
    Param(
        [Parameter(ParameterSetName = 'Mode', Position = 0)]
        [ValidateSet('Dark', 'Light', 'Auto')]
        [string]
        $Mode,

        [Parameter(ParameterSetName = 'Dark')]
        [switch]
        $Dark,

        [Parameter(ParameterSetName = 'Light')]
        [switch]
        $Light,

        [Parameter(ParameterSetName = 'Auto')]
        [switch]
        $Auto = (Get-LumosDefaultValue -Name 'Auto' -Value $false),

        [Parameter(ParameterSetName = 'Mode')]
        [Parameter(ParameterSetName = 'Auto')]
        [datetime]
        $Sunrise,

        [Parameter(ParameterSetName = 'Mode')]
        [Parameter(ParameterSetName = 'Auto')]
        [datetime]
        $Sunset,

        [Parameter(ParameterSetName = 'Mode')]
        [Parameter(ParameterSetName = 'Auto')]
        [ValidateRange(-720, 720)]
        [int]
        $SunriseOffset = (Get-LumosDefaultValue -Name 'SunriseOffset' -Value 0),

        [Parameter(ParameterSetName = 'Mode')]
        [Parameter(ParameterSetName = 'Auto')]
        [ValidateRange(-720, 720)]
        [int]
        $SunsetOffset = (Get-LumosDefaultValue -Name 'SunsetOffset' -Value 0),

        [switch]
        $ExcludeSystem = (Get-LumosDefaultValue -Name 'ExcludeSystem' -Value $false),

        [switch]
        $RestartExplorer = (Get-LumosDefaultValue -Name 'RestartExplorer' -Value $false),

        [switch]
        $IncludeOfficeProPlus = (Get-LumosDefaultValue -Name 'IncludeOfficeProPlus' -Value $false),

        [switch]
        $ExcludeApps = (Get-LumosDefaultValue -Name 'ExcludeApps' -Value $false),

        [string]
        $DarkWallpaper = (Get-LumosDefaultValue -Name 'DarkWallpaper' -Value $null),

        [string]
        $LightWallpaper = (Get-LumosDefaultValue -Name 'LightWallpaper' -Value $null),

        [scriptblock]
        $OnSwitch,

        [switch]
        $PassThru
    )

    if (($Sunrise -and -not $Sunset) -or ($Sunset -and -not $Sunrise)) {
        throw '-Sunrise and -Sunset must both be specified together.'
    }

    $HasOffset = $PSBoundParameters.ContainsKey('SunriseOffset') -or $PSBoundParameters.ContainsKey('SunsetOffset')

    if ($HasOffset -and $Sunrise) {
        throw '-SunriseOffset and -SunsetOffset cannot be combined with -Sunrise and -Sunset.'
    }

    # Surfaces the warning about an unreadable defaults file, which Get-LumosDefaultValue suppresses above
    $null = Get-LumosDefault

    if (-not $PSBoundParameters.ContainsKey('OnSwitch')) {
        $SavedOnSwitch = Get-LumosDefaultValue -Name 'OnSwitch'

        if ($SavedOnSwitch) {
            try {
                $OnSwitch = [scriptblock]::Create($SavedOnSwitch)
            }
            catch {
                Write-Warning "Ignoring the saved -OnSwitch script block, since it is not valid: $_"
            }
        }
    }

    if (($Sunrise -or $HasOffset) -and -not $Mode) { $Auto = $true }

    switch ($Mode) {
        'Dark' { $Dark = $true }
        'Light' { $Light = $true }
        'Auto' { $Auto = $true }
    }

    # Everything up to the ShouldProcess check below only works out what to do, without changing anything
    if ($Dark) {
        $Lumos = 0
    }
    elseif ($Light) {
        $Lumos = 1
    }
    elseif ($Auto) {
        if ($Sunrise) {
            $DayLight = [pscustomobject]@{ Sunrise = $Sunrise; Sunset = $Sunset; Polar = $null }
        }
        else {
            $UserLocation = Get-UserLocation

            if (-not $UserLocation) {
                Throw 'Could not get sunrise/sunset data for the current user.'
            }

            $DayLight = Get-LocalDaylight -Latitude $UserLocation.Latitude -Longitude $UserLocation.Longitude |
                Add-DaylightOffset -SunriseOffset $SunriseOffset -SunsetOffset $SunsetOffset
        }

        $IsDaytime = if ($DayLight.Polar) {
            $DayLight.Polar -eq 'Day'
        }
        else {
            # Only the times of day matter, and either can fall the other side of midnight (e.g. a custom
            # schedule of 07:00 to 00:30, or midsummer at high latitudes).
            $Now = (Get-Date).TimeOfDay
            $SunriseTime = $DayLight.Sunrise.TimeOfDay
            $SunsetTime = $DayLight.Sunset.TimeOfDay

            if ($SunriseTime -le $SunsetTime) {
                $Now -ge $SunriseTime -and $Now -lt $SunsetTime
            }
            else {
                $Now -ge $SunriseTime -or $Now -lt $SunsetTime
            }
        }

        $Lumos = [int]$IsDaytime
    }
    else {
        # Leaving Lumos as undefined will make it just alternate to whatever mode it currently is not
        $Lumos = 'Undefined'
    }

    if ($IsMacOS) {
        if ($PSVersionTable.PSVersion -lt [Version]'7.3') {
            Throw 'Lumos requires PowerShell 7.3 or later on MacOS, since older versions pass the AppleScript commands used to change the theme/wallpaper through incorrectly.'
        }

        $Platform = 'macOS'
    }
    elseif ($IsLinux) {
        $LinuxDesktop = Get-LinuxDesktop
        $Platform = "Linux ($LinuxDesktop)"
    }
    else {
        $Platform = 'Windows'
        $ThemeRegKey = 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Themes\Personalize'

        $CurrentSystemTheme = (Get-ItemProperty -Path $ThemeRegKey -Name 'SystemUsesLightTheme' -ErrorAction SilentlyContinue).SystemUsesLightTheme
        $CurrentAppsTheme = (Get-ItemProperty -Path $ThemeRegKey -Name 'AppsUseLightTheme' -ErrorAction SilentlyContinue).AppsUseLightTheme
    }

    if ($Platform -eq 'Windows') {
        if ($Lumos -eq 'Undefined') {
            # No -Dark/-Light/-Auto specified: toggle to whichever theme isn't currently active. With
            # -ExcludeSystem the System theme never changes, so the Apps theme has to be the reference.
            $CurrentTheme = if ($ExcludeSystem) { $CurrentAppsTheme } else { $CurrentSystemTheme }
            $Lumos = [int](-not [bool]$CurrentTheme)
        }

        $SetSystem = -not $ExcludeSystem -and $CurrentSystemTheme -ne $Lumos
        $SetApps = -not $ExcludeApps -and $CurrentAppsTheme -ne $Lumos
        $ThemeChanged = $SetSystem -or $SetApps
    }
    elseif ($Lumos -eq 'Undefined' -or $PassThru) {
        $CurrentTheme = Get-LumosTheme

        if ($Lumos -eq 'Undefined') {
            $Lumos = if ($CurrentTheme -eq 'Dark') { 1 } else { 0 }
        }

        $ThemeChanged = ($CurrentTheme -eq 'Light') -ne ($Lumos -eq 1)
    }

    $Status = if ($Lumos -eq 1) { 'Light' } else { 'Dark' }
    $Wallpaper = Select-Wallpaper -Lumos $Lumos -DarkWallpaper $DarkWallpaper -LightWallpaper $LightWallpaper
    $HasOnSwitch = $OnSwitch -and "$OnSwitch".Trim()

    $Action = "Switch to the $Status theme"
    if ($Wallpaper) { $Action += ", set the wallpaper to [$Wallpaper]" }
    if ($HasOnSwitch) { $Action += ', run the -OnSwitch script block' }

    if (-not $PSCmdlet.ShouldProcess($Platform, $Action)) { return }

    # The above covers all of the changes, so don't let -Confirm ask about each of them again
    $ConfirmPreference = 'None'

    if ($IsMacOS) {
        ### MacOS ###
        $DarkMode = if ($Lumos -eq 0) { 'true' } else { 'false' }
        Invoke-AppleScript -Command "tell application `"System Events`" to tell appearance preferences to set dark mode to $DarkMode"

        if ($Wallpaper) {
            $EscapedWallpaper = $Wallpaper -replace '(["\\])', '\$1'
            Invoke-AppleScript -Command "tell application `"System Events`" to tell current desktop to set picture to `"$EscapedWallpaper`""
        }
    }
    elseif ($IsLinux) {
        if ($LinuxDesktop -eq 'KDE') {
            ### Linux (KDE) ###
            # Just the color scheme, since applying a whole global theme would also replace the user's own
            # choice of icons, cursors and so on. Plasma's default style takes its colors from this too.
            $ColorScheme = if ($Lumos -eq 0) { 'BreezeDark' } else { 'BreezeLight' }

            Write-Verbose "Setting KDE color scheme to $ColorScheme.."
            Invoke-PlasmaCommand -Name 'plasma-apply-colorscheme' -Argument $ColorScheme

            if ($Wallpaper) {
                Invoke-PlasmaCommand -Name 'plasma-apply-wallpaperimage' -Argument $Wallpaper
            }
        }
        else {
            ### Linux (GNOME) ###
            $ColorScheme = if ($Lumos -eq 0) { 'prefer-dark' } else { 'prefer-light' }

            Write-Verbose "Setting GNOME color-scheme to $ColorScheme.."
            Invoke-GSettings -Arguments @('set', 'org.gnome.desktop.interface', 'color-scheme', $ColorScheme)

            if ($Wallpaper) {
                $WallpaperSegments = $Wallpaper.TrimStart('/') -split '/' | ForEach-Object { [uri]::EscapeDataString($_) }
                $WallpaperUri = 'file:///' + ($WallpaperSegments -join '/')
                $PictureUriKey = if ($Lumos -eq 0) { 'picture-uri-dark' } else { 'picture-uri' }
                Invoke-GSettings -Arguments @('set', 'org.gnome.desktop.background', $PictureUriKey, $WallpaperUri)
            }
        }
    }
    else {
        ### Windows ###
        $OfficeThemeRegKey = 'HKCU:\Software\Microsoft\Office\16.0\Common'

        if ($SetSystem) {
            Write-Verbose "Setting System to $Status Theme.."
            Set-ItemProperty -Path $ThemeRegKey -Name 'SystemUsesLightTheme' -Value $Lumos
        }

        if ($SetApps) {
            Write-Verbose "Setting Apps to $Status Theme.."
            Set-ItemProperty -Path $ThemeRegKey -Name 'AppsUseLightTheme' -Value $Lumos
        }

        # Only once both values are written, so that anything re-reading them in response sees the new theme
        if ($RestartExplorer -and -not $ExcludeSystem) {
            Write-Verbose 'Restarting Explorer to apply the theme change to the taskbar..'
            Stop-Process -ProcessName explorer
        }
        elseif ($ThemeChanged) {
            Write-Verbose 'Broadcasting a WM_SETTINGCHANGE message to apply the theme change..'
            Send-SettingChangeMessage
        }

        if ($IncludeOfficeProPlus) {
            $proPlusThemeValue = if ($Lumos -eq 0) {
                4
            } else {
                if (Test-Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\O365ProPlusRetail*") {
                    5
                } else {
                    0
                }
            }

            Write-Verbose "Setting OfficeProPlus to $Status with value: $proPlusThemeValue .."

            Set-ItemProperty -Path $OfficeThemeRegKey -Name 'UI Theme' -Value $proPlusThemeValue -Type DWORD

            $IdentitiesRegKey = $OfficeThemeRegKey + "\Roaming\Identities\"

            if (Test-Path $IdentitiesRegKey) {
                Get-ChildItem -Path $IdentitiesRegKey | ForEach-Object {
                    $identityPath = ($_.Name.Replace('HKEY_CURRENT_USER', 'HKCU:') + "\Settings\1186\{00000000-0000-0000-0000-000000000000}");

                    if (Get-ItemProperty -Path $identityPath -Name 'Data' -ErrorAction Ignore) {
                        Write-Verbose "Active identity path for ProPlus installation: $identityPath"

                        Set-ItemProperty -Path $identityPath -Name 'Data' -Value ([byte[]]($proPlusThemeValue, 0, 0, 0)) -Type Binary
                    }
                }
            }
        }

        if ($Wallpaper) {
            Set-Wallpaper $Wallpaper
        }
    }

    if ($Platform -ne 'Windows') {
        foreach ($Name in 'ExcludeSystem', 'ExcludeApps', 'IncludeOfficeProPlus') {
            if (Get-Variable -Name $Name -ValueOnly) {
                Write-Error "-$Name is not currently supported on $(if ($IsMacOS) { 'MacOS' } else { 'Linux' })."
            }
        }
    }

    if ($HasOnSwitch) {
        Write-Verbose 'Running the -OnSwitch script block..'

        # A problem with the script block shouldn't look like a failure to change the theme. Its output is kept
        # out of the way of -PassThru.
        try {
            & $OnSwitch $Status | Out-String -Stream | Write-Verbose
        }
        catch {
            Write-Error "The theme was changed, but the -OnSwitch script block failed: $_"
        }
    }

    if ($PassThru) {
        [pscustomobject]@{
            Theme     = $Status
            Changed   = [bool]$ThemeChanged
            Wallpaper = $Wallpaper
        }
    }
}
