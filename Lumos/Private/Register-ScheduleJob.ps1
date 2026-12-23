Function Register-ScheduleJob {
    <#
        .SYNOPSIS
            Creates or replaces a scheduled job that runs a PowerShell command, using launchd on macOS or
            systemd on Linux.

        .PARAMETER Name
            The name of the job: 'Lumos' or 'Lumos-Maintenance'.

        .PARAMETER Description
            A description of what the job does.

        .PARAMETER Command
            The PowerShell command to run.

        .PARAMETER Time
            When to run it. Each has an Hour and Minute, and optionally a Weekday (0 for Sunday).

        .PARAMETER RunAtLoad
            On macOS, also run it at login. systemd catches up on missed times by itself.

        .EXAMPLE
            Register-ScheduleJob -Name 'Lumos' -Description 'Lumos' -Command 'Invoke-Lumos -Auto' -Time @{ Hour = 7; Minute = 0 }
    #>
    [CmdletBinding()]
    Param(
        [Parameter(Mandatory)]
        [string]
        $Name,

        [Parameter(Mandatory)]
        [string]
        $Description,

        [Parameter(Mandatory)]
        [string]
        $Command,

        [Parameter(Mandatory)]
        [hashtable[]]
        $Time,

        [switch]
        $RunAtLoad
    )

    # The pwsh on PATH is normally a link that survives upgrades. $PSHOME can include the exact version, for
    # example with Homebrew or Snap.
    $PowerShellPath = (Get-Command -Name 'pwsh' -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1).Source
    if (-not $PowerShellPath) { $PowerShellPath = Join-Path $PSHOME 'pwsh' }

    $Argument = $PowerShellPath, '-NoProfile', '-NonInteractive', '-Command', $Command
    $FilePath = @(Get-ScheduleFilePath -Name $Name)
    $null = New-Item -ItemType Directory -Path (Split-Path $FilePath[0] -Parent) -Force

    if ($IsMacOS) {
        $Label = [System.IO.Path]::GetFileNameWithoutExtension($FilePath[0])
        $Plist = ConvertTo-LaunchdPlist -Label $Label -Argument $Argument -Time $Time -RunAtLoad:$RunAtLoad -LogPath (Join-Path $HOME 'Library/Logs/Lumos.log')
        [System.IO.File]::WriteAllText($FilePath[0], $Plist)

        # An agent has to be unloaded to pick up changes. That can still be finishing when launchctl returns,
        # in which case loading it again fails for a moment.
        $null = Invoke-LaunchCtl -Action 'bootout' -Label $Label

        foreach ($Attempt in 1..10) {
            if (Invoke-LaunchCtl -Action 'bootstrap' -Label $Label -Path $FilePath[0]) { return }
            Start-Sleep -Milliseconds 500
        }

        throw "launchd could not load [$($FilePath[0])]. Use -Verbose for more detail."
    }

    $Unit = ConvertTo-SystemdUnit -Description $Description -Argument $Argument -Time $Time
    [System.IO.File]::WriteAllText($FilePath[0], $Unit.Service)
    [System.IO.File]::WriteAllText($FilePath[1], $Unit.Timer)

    $Timer = Split-Path $FilePath[1] -Leaf

    foreach ($Arguments in @('daemon-reload'), @('enable', $Timer), @('restart', $Timer)) {
        if (-not (Invoke-SystemCtl -Arguments $Arguments)) {
            throw "'systemctl --user $Arguments' failed. Use -Verbose for more detail."
        }
    }
}
