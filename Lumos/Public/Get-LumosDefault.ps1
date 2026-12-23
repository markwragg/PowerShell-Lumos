Function Get-LumosDefault {
    <#
        .SYNOPSIS
            Gets the default preferences saved by Set-LumosDefault.

        .DESCRIPTION
            The Get-LumosDefault cmdlet returns the default preferences currently saved by Set-LumosDefault,
            such as whether -Auto is used by default on Invoke-Lumos. Preferences that haven't been saved are
            omitted - Invoke-Lumos falls back to its own built-in behavior for any preference that isn't
            saved here.

        .PARAMETER DefaultsPath
            Path to the file used to store default preferences. By default this is in the user's per-user
            data directory (~/.lumos).

        .EXAMPLE
            Get-LumosDefault

            Returns the currently saved default preferences.
    #>
    [cmdletbinding()]
    Param(
        # Path to the file used to store default preferences. By default this is in the user's per-user
        # data directory (~/.lumos).
        [string]
        $DefaultsPath = (Get-LumosUserDataPath -FileName 'Lumos.defaults.json')
    )

    $Defaults = $null

    if (Test-Path $DefaultsPath) {
        try {
            # PowerShell 7 saves this as UTF-8 without a byte order mark, which Windows PowerShell would misread.
            # The UTF-16 files saved by Windows PowerShell do have one, so they are still recognized.
            $Defaults = Get-Content $DefaultsPath -Raw -Encoding UTF8 -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop
        }
        catch {
            Write-Verbose "Could not read [$DefaultsPath]: $_"
        }

        if ($Defaults -isnot [System.Management.Automation.PSCustomObject]) {
            Write-Warning "Ignoring the saved defaults in [$DefaultsPath], since the file is not valid. Use Set-LumosDefault -Reset to remove it."
            $Defaults = $null
        }
    }

    if ($null -ne $Defaults) { $Defaults } else { [pscustomobject]@{} }
}
