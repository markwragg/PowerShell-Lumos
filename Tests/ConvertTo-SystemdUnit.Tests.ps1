if (-not $PSScriptRoot) { $PSScriptRoot = Split-Path $MyInvocation.MyCommand.Path -Parent }

$PSVersion = $PSVersionTable.PSVersion.Major
$Root = "$PSScriptRoot\..\"
$Module = 'Lumos'

if (Get-Module -Name $Module) {
    Remove-Module -Name $Module -Force
}
Import-Module "$Root\$Module" -Force
Describe "ConvertTo-SystemdUnit PS$PSVersion" {

    InModuleScope Lumos {

        BeforeAll {
            $PowerShell = if (Test-Path '/bin/sh') { '/bin/sh' } else { '/usr/bin/pwsh' }
            $Unit = ConvertTo-SystemdUnit -Description 'Lumos' -Argument $PowerShell, '-Command', 'a "b" 100% $c \d' `
                -Time @{ Hour = 7; Minute = 5 }, @{ Weekday = 3; Hour = 12; Minute = 30 }
        }

        It 'Should escape everything systemd would otherwise expand' {
            $Unit.Service | Should -BeLike '*ExecStart="*" "-Command" "a \"b\" 100%% $$c \\d"*'
        }

        It 'Should include each time, and catch up on missed ones' {
            $Unit.Timer | Should -BeLike "*OnCalendar=*-*-* 07:05:00`nOnCalendar=Wed *-*-* 12:30:00`n*"
            $Unit.Timer | Should -BeLike '*Persistent=true*'
        }

        It 'Should be accepted by systemd-analyze' -Skip:(-not (Get-Command 'systemd-analyze' -ErrorAction SilentlyContinue)) {
            $ServicePath = Join-Path $TestDrive 'lumos.service'
            $TimerPath = Join-Path $TestDrive 'lumos.timer'
            [System.IO.File]::WriteAllText($ServicePath, $Unit.Service)
            [System.IO.File]::WriteAllText($TimerPath, $Unit.Timer)

            # It exits successfully for some mistakes, but always names the file that has one
            $Output = systemd-analyze verify --user $ServicePath $TimerPath 2>&1 | Where-Object { $_ -match 'lumos\.(service|timer)' }
            $Output | Should -BeNullOrEmpty
        }
    }
}
