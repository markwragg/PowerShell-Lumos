Function ConvertTo-SystemdUnit {
    <#
        .SYNOPSIS
            Returns the contents of the service and timer files that make up a systemd timer on Linux.

        .PARAMETER Description
            A description of what the timer does.

        .PARAMETER Argument
            The program to run, followed by each of its arguments.

        .PARAMETER Time
            When to run it. Each has an Hour and Minute, and optionally a Weekday (0 for Sunday).

        .EXAMPLE
            ConvertTo-SystemdUnit -Description 'Lumos' -Argument '/usr/bin/pwsh', '-Version' -Time @{ Hour = 7; Minute = 0 }
    #>
    [CmdletBinding()]
    Param(
        [Parameter(Mandatory)]
        [string]
        $Description,

        [Parameter(Mandatory)]
        [string[]]
        $Argument,

        [Parameter(Mandatory)]
        [hashtable[]]
        $Time
    )

    # systemd expands % and $ itself, even inside quotes
    $Command = $Argument | ForEach-Object {
        '"' + $_.Replace('\', '\\').Replace('"', '\"').Replace('%', '%%').Replace('$', '$$') + '"'
    }

    $Calendar = foreach ($Item in $Time) {
        $Day = if ($Item.ContainsKey('Weekday')) { "$([DayOfWeek]$Item.Weekday)".Substring(0, 3) + ' ' }
        'OnCalendar={0}*-*-* {1:00}:{2:00}:00' -f $Day, $Item.Hour, $Item.Minute
    }

    [pscustomobject]@{
        Service = @(
            '[Unit]'
            "Description=$Description"
            '# When catching up at login, wait for the desktop if it is still starting'
            'After=graphical-session.target'
            ''
            '[Service]'
            'Type=oneshot'
            "ExecStart=$($Command -join ' ')"
            ''
        ) -join "`n"

        Timer   = @(
            '[Unit]'
            "Description=$Description"
            ''
            '[Timer]'
            $Calendar
            '# Catch up on a time missed while the computer was turned off'
            'Persistent=true'
            ''
            '[Install]'
            'WantedBy=timers.target'
            ''
        ) -join "`n"
    }
}
