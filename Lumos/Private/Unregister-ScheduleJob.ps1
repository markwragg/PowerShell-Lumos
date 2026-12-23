Function Unregister-ScheduleJob {
    <#
        .SYNOPSIS
            Stops and removes a job created by Register-ScheduleJob on macOS or Linux.

        .EXAMPLE
            Unregister-ScheduleJob -Name 'Lumos'
    #>
    [CmdletBinding()]
    Param(
        [Parameter(Mandatory)]
        [string]
        $Name
    )

    $FilePath = @(Get-ScheduleFilePath -Name $Name)

    if ($IsMacOS) {
        $null = Invoke-LaunchCtl -Action 'bootout' -Label ([System.IO.Path]::GetFileNameWithoutExtension($FilePath[0]))
    }
    else {
        $null = Invoke-SystemCtl -Arguments 'disable', '--now', (Split-Path $FilePath[1] -Leaf)
    }

    $FilePath | Where-Object { Test-Path -LiteralPath $_ } | Remove-Item -Force -Confirm:$false

    if (-not $IsMacOS) {
        $null = Invoke-SystemCtl -Arguments 'daemon-reload'
    }
}
