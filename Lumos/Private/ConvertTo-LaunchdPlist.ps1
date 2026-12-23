Function ConvertTo-LaunchdPlist {
    <#
        .SYNOPSIS
            Returns the contents of a macOS launchd agent file.

        .PARAMETER Label
            The unique name of the agent.

        .PARAMETER Argument
            The program to run, followed by each of its arguments.

        .PARAMETER Time
            When to run it. Each has an Hour and Minute, and optionally a Weekday (0 for Sunday).

        .PARAMETER RunAtLoad
            Also run it when the user logs in. launchd catches up on times missed while asleep, but not on
            those missed while the Mac was turned off.

        .PARAMETER LogPath
            The file to write any output to.

        .EXAMPLE
            ConvertTo-LaunchdPlist -Label 'io.wragg.lumos' -Argument 'pwsh', '-Version' -Time @{ Hour = 7; Minute = 0 } -LogPath ~/Lumos.log
    #>
    [CmdletBinding()]
    [OutputType([string])]
    Param(
        [Parameter(Mandatory)]
        [string]
        $Label,

        [Parameter(Mandatory)]
        [string[]]
        $Argument,

        [Parameter(Mandatory)]
        [hashtable[]]
        $Time,

        [switch]
        $RunAtLoad,

        [Parameter(Mandatory)]
        [string]
        $LogPath
    )

    $ArgumentXml = $Argument | ForEach-Object { "        <string>$([System.Security.SecurityElement]::Escape($_))</string>" }

    $TimeXml = foreach ($Item in $Time) {
        '        <dict>'
        foreach ($Key in 'Weekday', 'Hour', 'Minute') {
            if ($Item.ContainsKey($Key)) { "            <key>$Key</key><integer>$($Item[$Key])</integer>" }
        }
        '        </dict>'
    }

    $LogPath = [System.Security.SecurityElement]::Escape($LogPath)

    @(
        '<?xml version="1.0" encoding="UTF-8"?>'
        '<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">'
        '<plist version="1.0">'
        '<dict>'
        "    <key>Label</key><string>$([System.Security.SecurityElement]::Escape($Label))</string>"
        '    <key>ProgramArguments</key>'
        '    <array>'
        $ArgumentXml
        '    </array>'
        '    <key>StartCalendarInterval</key>'
        '    <array>'
        $TimeXml
        '    </array>'
        "    <key>RunAtLoad</key><$("$RunAtLoad".ToLowerInvariant())/>"
        "    <key>StandardOutPath</key><string>$LogPath</string>"
        "    <key>StandardErrorPath</key><string>$LogPath</string>"
        '</dict>'
        '</plist>'
        ''
    ) -join "`n"
}
