Function Invoke-SystemCtl {
    <#
        .SYNOPSIS
            Runs systemctl for the current user on Linux, returning whether it succeeded.

        .EXAMPLE
            Invoke-SystemCtl -Arguments 'enable', 'lumos.timer'
    #>
    [CmdletBinding()]
    [OutputType([bool])]
    Param(
        [Parameter(Mandatory)]
        [string[]]
        $Arguments
    )

    $Output = & systemctl --user @Arguments 2>&1
    Write-Verbose "systemctl --user $Arguments : $Output"

    $LASTEXITCODE -eq 0
}
