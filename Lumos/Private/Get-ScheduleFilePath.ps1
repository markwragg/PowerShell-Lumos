Function Get-ScheduleFilePath {
    <#
        .SYNOPSIS
            Returns the path(s) of the files that define a scheduled job on macOS or Linux.

        .DESCRIPTION
            A launchd agent is a single file on macOS. On Linux a systemd timer needs two: the service to run,
            and then the timer that runs it.

        .EXAMPLE
            Get-ScheduleFilePath -Name 'Lumos'
    #>
    [CmdletBinding()]
    [OutputType([string])]
    Param(
        [Parameter(Mandatory)]
        [string]
        $Name
    )

    $Name = $Name.ToLowerInvariant()

    if ($IsMacOS) {
        Join-Path $HOME "Library/LaunchAgents/io.wragg.$Name.plist"
    }
    else {
        $ConfigPath = if ($env:XDG_CONFIG_HOME) { $env:XDG_CONFIG_HOME } else { Join-Path $HOME '.config' }
        Join-Path $ConfigPath "systemd/user/$Name.service"
        Join-Path $ConfigPath "systemd/user/$Name.timer"
    }
}
