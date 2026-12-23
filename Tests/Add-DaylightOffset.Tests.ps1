if (-not $PSScriptRoot) { $PSScriptRoot = Split-Path $MyInvocation.MyCommand.Path -Parent }

$PSVersion = $PSVersionTable.PSVersion.Major
$Root = "$PSScriptRoot\..\"
$Module = 'Lumos'

if (Get-Module -Name $Module) {
    Remove-Module -Name $Module -Force
}
Import-Module "$Root\$Module" -Force
Describe "Add-DaylightOffset PS$PSVersion" {

    InModuleScope Lumos {

        BeforeAll {
            $DayLight = [pscustomobject]@{ Sunrise = [datetime]'2026-01-01 08:00'; Sunset = [datetime]'2026-01-01 16:00'; Polar = $null }
        }

        It 'Should move each time by its own offset' {
            $Result = $DayLight | Add-DaylightOffset -SunriseOffset 20 -SunsetOffset -30

            $Result.Sunrise | Should -Be ([datetime]'2026-01-01 08:20')
            $Result.Sunset | Should -Be ([datetime]'2026-01-01 15:30')
        }

        It 'Should leave a polar day alone' {
            $Polar = [pscustomobject]@{ Sunrise = $null; Sunset = $null; Polar = 'Day' }

            ($Polar | Add-DaylightOffset -SunsetOffset -30).Polar | Should -Be 'Day'
        }

        It 'Should throw when offsets of <Sunrise> and <Sunset> leave no <Missing>' -ForEach @(
            @{ Sunrise = 300; Sunset = -300; Missing = 'day' }
            @{ Sunrise = -500; Sunset = 500; Missing = 'night' }
        ) {
            { $DayLight | Add-DaylightOffset -SunriseOffset $Sunrise -SunsetOffset $Sunset } | Should -Throw '*smaller offsets*'
        }
    }
}
