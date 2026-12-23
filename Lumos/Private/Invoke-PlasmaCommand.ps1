Function Invoke-PlasmaCommand {
    <#
        .SYNOPSIS
            Executes one of KDE Plasma's plasma-apply-* commands.

        .EXAMPLE
            Invoke-PlasmaCommand -Name 'plasma-apply-colorscheme' -Argument 'BreezeDark'
    #>
    [CmdletBinding()]
    Param(
        [Parameter(Mandatory)]
        [string]
        $Name,

        [Parameter(Mandatory)]
        [string]
        $Argument
    )

    $Output = & $Name $Argument 2>&1
    Write-Verbose "$Name $Argument : $Output"

    if ($LASTEXITCODE -ne 0) {
        Write-Error "$Name failed: $Output"
    }
}
