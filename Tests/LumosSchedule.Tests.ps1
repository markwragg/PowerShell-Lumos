if (-not $PSScriptRoot) { $PSScriptRoot = Split-Path $MyInvocation.MyCommand.Path -Parent }

$PSVersion = $PSVersionTable.PSVersion.Major
$Root = "$PSScriptRoot\..\"
$Module = 'Lumos'

if (Get-Module -Name $Module) {
    Remove-Module -Name $Module -Force
}
Import-Module "$Root\$Module" -Force
# Covers scheduling on macOS and Linux from end to end, with only the commands that talk to launchd/systemd mocked
Describe "Scheduling on macOS and Linux PS$PSVersion" -Skip:($PSVersionTable.PSEdition -eq 'Desktop') {

    InModuleScope Lumos {

        BeforeAll {
            # If a test ever ends up on the Windows path, it must not change the real tasks of whoever is running it
            foreach ($Command in 'Register-ScheduledTask', 'Unregister-ScheduledTask', 'Get-ScheduledTask') {
                if (Get-Command $Command -ErrorAction SilentlyContinue) {
                    Mock $Command { throw 'A macOS/Linux test tried to use the Windows Task Scheduler.' }
                }
            }
        }

        Context 'Scheduling on <Platform>' -ForEach @(
            @{ Platform = 'MacOS' }
            @{ Platform = 'Linux' }
        ) {

            BeforeEach {
                Set-Variable -Name 'IsMacOS' -Value ($Platform -eq 'MacOS') -Force -Scope Script
                Set-Variable -Name 'IsLinux' -Value ($Platform -eq 'Linux') -Force -Scope Script
                Set-Variable -Name 'PSVersionTable' -Value @{ PSVersion = [version]'7.6'; PSEdition = 'Core' } -Force -Scope Script

                $Script:Folder = Join-Path $TestDrive ([guid]::NewGuid())
                $null = New-Item -ItemType Directory -Path $Script:Folder

                Mock Get-ScheduleFilePath {
                    $Extensions = if ($IsMacOS) { 'plist' } else { 'service', 'timer' }
                    foreach ($Extension in $Extensions) { Join-Path $Script:Folder "agents/$($Name.ToLower()).$Extension" }
                }
                Mock Get-LumosUserDataPath { Join-Path $Script:Folder $FileName }
                Mock Get-LumosDefaultValue { $Value }
                Mock Get-Command { [pscustomobject]@{ Source = '/usr/bin/pwsh' } } -ParameterFilter { $Name -eq 'pwsh' }
                Mock Get-Command { $true } -ParameterFilter { $Name -eq 'systemctl' }
                Mock Invoke-LaunchCtl { $true }
                Mock Invoke-SystemCtl { $true }
                Mock Start-Sleep {}
                Mock Resolve-WallpaperPath { $Path }
                Mock Get-UserLocation { [pscustomobject]@{ Latitude = 51.5; Longitude = -0.1 } }
                Mock Get-LocalDaylight { [pscustomobject]@{ Sunrise = [datetime]'07:10:48'; Sunset = [datetime]'19:20:30'; Polar = $null } }

                # The text of every file that defines a job
                function Get-JobText ($Name) { (Get-ScheduleFilePath -Name $Name | ForEach-Object { Get-Content -LiteralPath $_ -Raw }) -join '' -replace '&apos;', "'" }
            }

            AfterAll {
                Remove-Variable -Name 'IsMacOS', 'IsLinux', 'PSVersionTable' -Scope Script -Force -ErrorAction SilentlyContinue
            }

            It 'Should register both jobs, and return them' {
                $Tasks = Register-LumosScheduledTask -DarkWallpaper '/dark.png' -SunsetOffset -30

                $Tasks.TaskName | Should -Be 'Lumos', 'Lumos-Maintenance'
                $Tasks.State | Should -Be 'Ready', 'Ready'
                $Tasks[0].Schedule | Should -Be 'Light 07:10, Dark 18:50'
                $Tasks[0].PSObject.TypeNames | Should -Contain 'Lumos.ScheduledTask'

                Get-JobText 'Lumos' | Should -BeLike "*Invoke-Lumos -Auto -Sunrise '07:10:00' -Sunset '18:50:00' -DarkWallpaper '/dark.png'*"
                Get-JobText 'Lumos-Maintenance' | Should -BeLike '*Update-LumosScheduledTask -SunsetOffset -30*'
            }

            It 'Should load the jobs' {
                Register-LumosScheduledTask

                if ($IsMacOS) {
                    Should -Invoke Invoke-LaunchCtl -Times 2 -Exactly -ParameterFilter { $Action -eq 'bootstrap' }
                }
                else {
                    Should -Invoke Invoke-SystemCtl -Times 1 -Exactly -ParameterFilter { "$Arguments" -eq 'enable lumos.timer' }
                    Should -Invoke Invoke-SystemCtl -Times 1 -Exactly -ParameterFilter { "$Arguments" -eq 'restart lumos.timer' }
                }
            }

            It 'Should throw when a job cannot be loaded' {
                Mock Invoke-LaunchCtl { $false }
                Mock Invoke-SystemCtl { $false }

                { Register-LumosScheduledTask } | Should -Throw '*Use -Verbose for more detail.'
            }

            It 'Should remove the maintenance job when changing to fixed times' {
                Register-LumosScheduledTask
                $Tasks = @(Register-LumosScheduledTask -Sunrise '06:00' -Sunset '20:00')

                $Tasks.TaskName | Should -Be 'Lumos'
                $Tasks[0].ScheduleSource | Should -Be 'Custom'
                Get-ScheduleFilePath -Name 'Lumos-Maintenance' | Should -Not -Exist
            }

            It 'Should update only the times, without touching the maintenance job that is running the update' {
                Register-LumosScheduledTask -DarkWallpaper '/dark.png'
                Get-ScheduleFilePath -Name 'Lumos-Maintenance' | ForEach-Object { Set-Content -LiteralPath $_ -Value 'untouched' }
                Mock Get-LocalDaylight { [pscustomobject]@{ Sunrise = [datetime]'07:20:10'; Sunset = [datetime]'19:00:59'; Polar = $null } }

                Update-LumosScheduledTask

                Get-JobText 'Lumos' | Should -BeLike "*-Sunrise '07:20:00' -Sunset '19:00:00' -DarkWallpaper '/dark.png'*"
                Get-JobText 'Lumos-Maintenance' | Should -BeLike 'untouched*'
                (Get-LumosScheduledTask)[0].Schedule | Should -Be 'Light 07:20, Dark 19:00'
            }

            It 'Should not change anything with Update-LumosScheduledTask -WhatIf' {
                Register-LumosScheduledTask
                Mock Get-LocalDaylight { [pscustomobject]@{ Sunrise = [datetime]'05:00'; Sunset = [datetime]'21:00'; Polar = $null } }

                Update-LumosScheduledTask -WhatIf

                (Get-LumosScheduledTask)[0].Schedule | Should -Be 'Light 07:10, Dark 19:20'
            }

            It 'Should remove everything with Unregister-LumosScheduledTask, unless -WhatIf is used' {
                Register-LumosScheduledTask

                Unregister-LumosScheduledTask -WhatIf
                @(Get-LumosScheduledTask).Count | Should -Be 2

                Unregister-LumosScheduledTask
                Get-LumosScheduledTask | Should -BeNullOrEmpty
                Get-ChildItem (Join-Path $Script:Folder 'agents') | Should -BeNullOrEmpty
            }

            It 'Should throw for -<_>, which is Windows only' -ForEach 'FromNightLight', 'ExcludeSystem', 'RestartExplorer', 'ExcludeApps', 'IncludeOfficeProPlus' {
                $Parameters = @{ $_ = $true }
                { Register-LumosScheduledTask @Parameters } | Should -Throw '*only supported on Windows*'
            }
        }

        It 'Should throw on Linux without systemd' {
            Set-Variable -Name 'IsMacOS' -Value $false -Force -Scope Script
            Set-Variable -Name 'IsLinux' -Value $true -Force -Scope Script
            Mock Get-Command {} -ParameterFilter { $Name -eq 'systemctl' }

            try {
                { Register-LumosScheduledTask } | Should -Throw '*systemd*'
            }
            finally {
                Remove-Variable -Name 'IsMacOS', 'IsLinux' -Scope Script -Force
            }
        }
    }
}
