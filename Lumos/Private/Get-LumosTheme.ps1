Function Get-LumosTheme {
    <#
        .SYNOPSIS
            Returns whether the OS is currently using the 'Dark' or 'Light' theme.

        .DESCRIPTION
            Windows has separate System and Apps themes. Use -Apps to get the Apps theme instead of the System
            one. macOS and Linux only have one theme, so -Apps makes no difference there.

        .EXAMPLE
            Get-LumosTheme
    #>
    [CmdletBinding()]
    [OutputType([string])]
    Param(
        [switch]
        $Apps
    )

    # Reading the theme is always safe, so has to work even when the caller is using -WhatIf or -Confirm
    $IsDark = if ($IsMacOS) {
        $DarkMode = Invoke-AppleScript -Command 'tell application "System Events" to tell appearance preferences to get dark mode' -WhatIf:$false -Confirm:$false
        "$DarkMode".Trim() -eq 'true'
    }
    elseif ($IsLinux) {
        if ((Get-LinuxDesktop) -eq 'KDE') {
            (Get-KdeTheme) -eq 'Dark'
        }
        else {
            $ColorScheme = Invoke-GSettings -Arguments @('get', 'org.gnome.desktop.interface', 'color-scheme') -WhatIf:$false -Confirm:$false
            "$ColorScheme" -match 'prefer-dark'
        }
    }
    else {
        $Name = if ($Apps) { 'AppsUseLightTheme' } else { 'SystemUsesLightTheme' }
        $Value = (Get-ItemProperty -Path 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Themes\Personalize' -Name $Name -ErrorAction SilentlyContinue).$Name
        $Value -eq 0
    }

    if ($IsDark) { 'Dark' } else { 'Light' }
}
