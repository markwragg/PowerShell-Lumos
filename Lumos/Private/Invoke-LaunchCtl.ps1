Function Invoke-LaunchCtl {
    <#
        .SYNOPSIS
            Runs launchctl for one of the current user's agents on macOS, returning whether it succeeded.

        .EXAMPLE
            Invoke-LaunchCtl -Action 'bootstrap' -Label 'io.wragg.lumos' -Path ~/Library/LaunchAgents/io.wragg.lumos.plist
    #>
    [CmdletBinding()]
    [OutputType([bool])]
    Param(
        [Parameter(Mandatory)]
        [ValidateSet('bootstrap', 'bootout', 'print')]
        [string]
        $Action,

        [Parameter(Mandatory)]
        [string]
        $Label,

        [string]
        $Path
    )

    $Domain = "gui/$(/usr/bin/id -u)"

    # An agent is loaded from its file, but referred to by its label from then on
    # An 'if' unwraps a single item array, and splatting the string that leaves would pass each character
    # as its own argument, so the type is needed.
    [string[]]$Arguments = if ($Action -eq 'bootstrap') { $Domain, $Path } else { "$Domain/$Label" }

    $Output = & /bin/launchctl $Action @Arguments 2>&1
    Write-Verbose "launchctl $Action $Arguments : $Output"

    $LASTEXITCODE -eq 0
}
