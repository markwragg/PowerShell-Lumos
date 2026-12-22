if (-not $PSScriptRoot) { $PSScriptRoot = Split-Path $MyInvocation.MyCommand.Path -Parent }

$PSVersion = $PSVersionTable.PSVersion.Major
$Root = "$PSScriptRoot\..\"
$Module = 'Lumos'

if (Get-Module -Name $Module) {
    Remove-Module -Name $Module -Force
}
Import-Module "$Root\$Module" -Force

Describe "Get-LocalDaylight PS$PSVersion" {

    InModuleScope Lumos {

        BeforeAll {
            Mock Invoke-RestMethod {}
        }

        # Published times (rounded to the minute), as UTC so that these pass in any time zone. The locations
        # far from UTC are regression tests: their sunrise and sunset fall on different UTC dates.
        It 'Should return the right sunrise and sunset for <Place> on <Date>' -ForEach @(
            @{ Place = 'London'; Latitude = 51.5074; Longitude = -0.1278; Date = '2026-12-22'; Sunrise = '2026-12-22 08:04'; Sunset = '2026-12-22 15:54' }
            @{ Place = 'London'; Latitude = 51.5074; Longitude = -0.1278; Date = '2026-06-21'; Sunrise = '2026-06-21 03:43'; Sunset = '2026-06-21 20:21' }
            @{ Place = 'Los Angeles'; Latitude = 34.0522; Longitude = -118.2437; Date = '2026-12-22'; Sunrise = '2026-12-22 14:55'; Sunset = '2026-12-23 00:48' }
            @{ Place = 'Sydney'; Latitude = -33.8688; Longitude = 151.2093; Date = '2026-12-22'; Sunrise = '2026-12-21 18:41'; Sunset = '2026-12-22 09:05' }
        ) {
            $Result = Get-LocalDaylight -Latitude $Latitude -Longitude $Longitude -Date $Date

            [Math]::Abs(($Result.Sunrise.ToUniversalTime() - [datetime]$Sunrise).TotalMinutes) | Should -BeLessThan 3
            [Math]::Abs(($Result.Sunset.ToUniversalTime() - [datetime]$Sunset).TotalMinutes) | Should -BeLessThan 3
            $Result.Polar | Should -Be $null
        }

        It 'Should return local times' {
            (Get-LocalDaylight -Latitude 51.5 -Longitude 0).Sunrise.Kind | Should -Be 'Local'
        }

        It 'Should report polar <Polar> in Tromso on <Date>' -ForEach @(
            @{ Date = '2026-06-21'; Polar = 'Day' }
            @{ Date = '2026-12-21'; Polar = 'Night' }
        ) {
            $Result = Get-LocalDaylight -Latitude 69.6492 -Longitude 18.9553 -Date $Date

            $Result.Polar | Should -Be $Polar
            $Result.Sunrise | Should -Be $null
            $Result.Sunset | Should -Be $null
        }

        It 'Should not need network access' {
            $null = Get-LocalDaylight -Latitude 51.5 -Longitude 0
            Should -Invoke Invoke-RestMethod -Times 0 -Exactly
        }
    }
}
