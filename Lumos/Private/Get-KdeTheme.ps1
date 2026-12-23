Function Get-KdeTheme {
    <#
        .SYNOPSIS
            Returns whether KDE Plasma's current color scheme is 'Dark' or 'Light'.

        .DESCRIPTION
            Reads KDE's settings files, since there's no command that returns the current color scheme in a
            form that isn't translated. The window background color is the best guide, as it also works for
            schemes that don't have "dark" in their name.

        .PARAMETER ConfigPath
            The folder KDE's settings are stored in.

        .EXAMPLE
            Get-KdeTheme
    #>
    [CmdletBinding()]
    [OutputType([string])]
    Param(
        [string]
        $ConfigPath = $(if ($env:XDG_CONFIG_HOME) { $env:XDG_CONFIG_HOME } else { Join-Path $HOME '.config' })
    )

    # The user's own settings come first, then the defaults set by whichever global theme they've chosen
    $Files = 'kdeglobals', 'kdedefaults/kdeglobals' | ForEach-Object { Join-Path $ConfigPath $_ }

    foreach ($File in $Files) {
        if (-not (Test-Path -LiteralPath $File)) { continue }

        $Section = $null
        $Scheme = $null
        $Background = $null

        foreach ($Line in (Get-Content -LiteralPath $File)) {
            if ($Line -match '^\s*\[(.+)\]\s*$') { $Section = $Matches[1] }
            elseif ($Section -eq 'General' -and $Line -match '^ColorScheme=(.+)$') { $Scheme = $Matches[1] }
            elseif ($Section -eq 'Colors:Window' -and $Line -match '^BackgroundNormal=(\d+),(\d+),(\d+)') {
                $Background = [int]$Matches[1], [int]$Matches[2], [int]$Matches[3]
            }
        }

        if ($Background) {
            $Brightness = 0.299 * $Background[0] + 0.587 * $Background[1] + 0.114 * $Background[2]
            return $(if ($Brightness -lt 128) { 'Dark' } else { 'Light' })
        }

        if ($Scheme) {
            return $(if ($Scheme -match 'dark') { 'Dark' } else { 'Light' })
        }
    }

    # Plasma's own default
    'Light'
}
