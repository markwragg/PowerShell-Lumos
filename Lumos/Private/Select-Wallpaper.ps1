Function Select-Wallpaper {
    <#
        .SYNOPSIS
            Returns the full path of the wallpaper to use for the theme being applied, if there is one.

        .DESCRIPTION
            A missing file is a warning rather than an error, so that (for example) a scheduled task still
            switches the theme after its wallpaper has been deleted.

        .PARAMETER Lumos
            The theme being applied: 0 for Dark, 1 for Light.

        .EXAMPLE
            Select-Wallpaper -Lumos 0 -DarkWallpaper C:\dark.png -LightWallpaper C:\light.png
    #>
    [CmdletBinding()]
    Param(
        [Parameter(Mandatory)]
        [int]
        $Lumos,

        [string]
        $DarkWallpaper,

        [string]
        $LightWallpaper
    )

    $Path = if ($Lumos -eq 0) { $DarkWallpaper } else { $LightWallpaper }

    if ($Path) {
        try {
            Resolve-WallpaperPath -Path $Path
        }
        catch {
            Write-Warning "$_ The wallpaper has not been changed."
        }
    }
}
