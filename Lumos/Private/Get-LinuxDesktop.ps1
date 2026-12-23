Function Get-LinuxDesktop {
    <#
        .SYNOPSIS
            Returns which supported Linux desktop is in use, 'KDE' or 'GNOME', throwing if there isn't one.

        .DESCRIPTION
            Anything that isn't KDE Plasma is treated as GNOME if it has gsettings, since several other
            desktops follow the same GNOME setting.

        .EXAMPLE
            Get-LinuxDesktop
    #>
    [CmdletBinding()]
    [OutputType([string])]
    Param()

    # A systemd timer doesn't always inherit XDG_CURRENT_DESKTOP, so fall back to looking for Plasma itself
    $IsKde = if ($env:XDG_CURRENT_DESKTOP) {
        ($env:XDG_CURRENT_DESKTOP -split ':') -contains 'KDE'
    }
    else {
        [bool](Get-Process -Name 'plasmashell' -ErrorAction SilentlyContinue)
    }

    if ($IsKde) {
        if (-not (Get-Command -Name 'plasma-apply-colorscheme' -ErrorAction SilentlyContinue)) {
            throw 'Lumos needs plasma-apply-colorscheme to change the theme on KDE, which was not found on this system. It is included with KDE Plasma 5.21 and later.'
        }

        return 'KDE'
    }

    if (-not (Get-Command -Name 'gsettings' -ErrorAction SilentlyContinue)) {
        throw 'Lumos only currently supports Linux via GNOME (using gsettings) or KDE Plasma, neither of which was found on this system.'
    }

    'GNOME'
}
