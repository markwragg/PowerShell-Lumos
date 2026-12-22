Function Resolve-WallpaperPath {
    <#
        .SYNOPSIS
            Returns the full path of a wallpaper file, throwing if it doesn't exist.

        .DESCRIPTION
            The OS (and a scheduled task, or a later session using a saved default) won't resolve a relative
            path against PowerShell's current location, so it needs to be made absolute up front.

        .EXAMPLE
            Resolve-WallpaperPath -Path ./dark.png
    #>
    [CmdletBinding()]
    Param(
        [Parameter(Mandatory)]
        [string]
        $Path
    )

    $FullPath = $PSCmdlet.GetUnresolvedProviderPathFromPSPath($Path)

    if (-not (Test-Path -LiteralPath $FullPath -PathType Leaf)) {
        throw "Could not find the wallpaper file [$FullPath]."
    }

    $FullPath
}
