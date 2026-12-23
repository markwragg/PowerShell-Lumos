if (-not $PSScriptRoot) { $PSScriptRoot = Split-Path $MyInvocation.MyCommand.Path -Parent }

$PSVersion = $PSVersionTable.PSVersion.Major
$Root = "$PSScriptRoot\..\"
$Module = 'Lumos'

if (Get-Module -Name $Module) {
    Remove-Module -Name $Module -Force
}
Import-Module "$Root\$Module" -Force
Describe "Get-Lumos PS$PSVersion" {

    InModuleScope Lumos {

        BeforeAll {
            Mock Get-LumosTheme { if ($Apps) { 'Light' } else { 'Dark' } }
            Mock Get-LumosDefaultValue { $Value }
            Mock Get-UserLocation { [pscustomobject]@{ Latitude = 51.5; Longitude = -0.1; Source = 'Saved' } }
            Mock Get-LocalDaylight { [pscustomobject]@{ Sunrise = [datetime]'08:00'; Sunset = [datetime]'16:00'; Polar = $null } }
            Mock Get-LumosScheduledTask {}
        }

        It 'Should return the theme, times and location when there is no schedule' {
            $Result = Get-Lumos

            $Result.Theme | Should -Be 'Dark'
            $Result.AppsTheme | Should -Be 'Light'
            $Result.Scheduled | Should -Be $false
            $Result.NextSwitch | Should -BeNullOrEmpty
            $Result.Sunrise | Should -Be ([datetime]'08:00')
            $Result.Latitude | Should -Be 51.5
            $Result.LocationSource | Should -Be 'Saved'
        }

        It 'Should include saved offsets when there is no schedule' {
            Mock Get-LumosDefaultValue { if ($Name -eq 'SunsetOffset') { -30 } else { $Value } }

            (Get-Lumos).Sunset | Should -Be ([datetime]'15:30')
        }

        It 'Should return the next switch from the schedule' {
            Mock Get-LumosScheduledTask {
                [pscustomobject]@{ TaskName = 'Lumos'; State = 'Ready'; ScheduleSource = 'Location'; Sunrise = [datetime]'07:10'; Sunset = [datetime]'19:20' }
                [pscustomobject]@{ TaskName = 'Lumos-Maintenance'; State = 'Ready'; ScheduleSource = 'Location' }
            }
            Mock Get-NextSwitch { [pscustomobject]@{ Theme = 'Dark'; Time = [datetime]'19:20' } }

            $Result = Get-Lumos

            $Result.Scheduled | Should -Be $true
            $Result.ScheduleSource | Should -Be 'Location'
            $Result.NextTheme | Should -Be 'Dark'
            $Result.NextSwitch | Should -Be ([datetime]'19:20')
            $Result.Sunrise.TimeOfDay | Should -Be ([timespan]'07:10')
            $Result.Latitude | Should -Be 51.5
        }

        It 'Should not look up the location for a fixed schedule' {
            Mock Get-LumosScheduledTask {
                [pscustomobject]@{ TaskName = 'Lumos'; State = 'Ready'; ScheduleSource = 'Custom'; Sunrise = [datetime]'07:00'; Sunset = [datetime]'19:00' }
            }

            (Get-Lumos).Latitude | Should -BeNullOrEmpty
            Should -Invoke Get-UserLocation -Times 0 -Exactly
        }

        It 'Should treat a disabled task as not scheduled' {
            Mock Get-LumosScheduledTask {
                [pscustomobject]@{ TaskName = 'Lumos'; State = 'Disabled'; ScheduleSource = 'Custom'; Sunrise = [datetime]'07:00'; Sunset = [datetime]'19:00' }
            }

            (Get-Lumos).Scheduled | Should -Be $false
        }

        It 'Should still return the theme when the location lookup fails' {
            Mock Get-UserLocation { throw 'offline' }

            $Result = Get-Lumos -WarningVariable Warnings -WarningAction SilentlyContinue

            $Result.Theme | Should -Be 'Dark'
            $Result.Sunrise | Should -BeNullOrEmpty
            "$Warnings" | Should -BeLike '*offline*'
        }
    }
}
