if (-not $PSScriptRoot) { $PSScriptRoot = Split-Path $MyInvocation.MyCommand.Path -Parent }

$PSVersion = $PSVersionTable.PSVersion.Major
$Root = "$PSScriptRoot\..\"
$Module = 'Lumos'

if (Get-Module -Name $Module) {
    Remove-Module -Name $Module -Force
}
Import-Module "$Root\$Module" -Force

# Uses the real launchd or systemd, so it replaces and then removes any Lumos schedule belonging to whoever runs it.
# It's therefore only for the temporary machines used by GitHub Actions.
$Skip = $env:GITHUB_ACTIONS -ne 'true' -or -not ($IsMacOS -or $IsLinux)

Describe "Scheduling with the real launchd or systemd PS$PSVersion" -Skip:$Skip {

    InModuleScope Lumos {

        BeforeAll {
            Mock Get-UserLocation { [pscustomobject]@{ Latitude = 51.5; Longitude = -0.1; Source = 'Test' } }

            # Asks the system directly, rather than relying on the functions being tested
            function Test-JobLoaded ($Name) {
                if ($IsMacOS) {
                    $null = & /bin/launchctl print "gui/$(/usr/bin/id -u)/io.wragg.$Name" 2>&1
                }
                else {
                    $null = & systemctl --user is-active "$Name.timer" 2>&1
                }
                $LASTEXITCODE -eq 0
            }
        }

        AfterAll {
            Unregister-LumosScheduledTask -WarningAction SilentlyContinue
            Unregister-ScheduleJob -Name 'Lumos-Test'
        }

        It 'Should register, replace and remove the schedule' {
            $Tasks = Register-LumosScheduledTask
            $Tasks.TaskName | Should -Be 'Lumos', 'Lumos-Maintenance'
            $Tasks.State | Should -Be 'Ready', 'Ready'
            Test-JobLoaded 'lumos' | Should -BeTrue
            Test-JobLoaded 'lumos-maintenance' | Should -BeTrue

            # Fixed times don't need the maintenance job
            $Tasks = @(Register-LumosScheduledTask -Sunrise '06:01' -Sunset '20:02')
            $Tasks.TaskName | Should -Be 'Lumos'
            $Tasks[0].State | Should -Be 'Ready'
            Test-JobLoaded 'lumos-maintenance' | Should -BeFalse

            $Loaded = if ($IsMacOS) {
                & /bin/launchctl print "gui/$(/usr/bin/id -u)/io.wragg.lumos" 2>&1
            }
            else {
                & systemctl --user show 'lumos.timer' --property TimersCalendar 2>&1
            }
            $Pattern = if ($IsMacOS) { '"Minute" => 2\b' } else { '20:02:00' }
            "$Loaded" | Should -Match $Pattern

            Unregister-LumosScheduledTask
            Test-JobLoaded 'lumos' | Should -BeFalse
            Get-LumosScheduledTask | Should -BeNullOrEmpty
        }

        It 'Should run the command exactly as it was given' {
            $OutputPath = Join-Path $TestDrive 'output.txt'
            $Text = 'It''s 100% "$HOME" <&> \d'
            $Command = "[System.IO.File]::WriteAllText('$OutputPath', '$($Text.Replace("'", "''"))')"

            # launchd runs it straight away because of -RunAtLoad
            Register-ScheduleJob -Name 'Lumos-Test' -Description 'Lumos test' -Command $Command -Time @{ Hour = 0; Minute = 0 } -RunAtLoad
            if ($IsLinux) { Invoke-SystemCtl -Arguments 'start', 'lumos-test.service' | Should -BeTrue }

            foreach ($Attempt in 1..60) {
                if ((Test-Path $OutputPath) -and (Get-Item $OutputPath).Length) { break }
                Start-Sleep -Milliseconds 500
            }

            $OutputPath | Should -Exist
            Get-Content $OutputPath -Raw | Should -BeExactly $Text
        }
    }
}
