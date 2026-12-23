if (-not $PSScriptRoot) { $PSScriptRoot = Split-Path $MyInvocation.MyCommand.Path -Parent }

$PSVersion = $PSVersionTable.PSVersion.Major
$Root = "$PSScriptRoot\..\"
$Module = 'Lumos'

if (Get-Module -Name $Module) {
    Remove-Module -Name $Module -Force
}
Import-Module "$Root\$Module" -Force
Describe "Get-NextSwitch PS$PSVersion" {

    InModuleScope Lumos {

        It 'Should return <Theme> at <Expected> when it is <Now>' -ForEach @(
            @{ Now = '2026-06-01 06:00'; Sunset = '19:00'; Theme = 'Light'; Expected = '2026-06-01 07:00' }
            @{ Now = '2026-06-01 07:00'; Sunset = '19:00'; Theme = 'Dark'; Expected = '2026-06-01 19:00' }
            @{ Now = '2026-06-01 20:00'; Sunset = '19:00'; Theme = 'Light'; Expected = '2026-06-02 07:00' }
            @{ Now = '2026-06-01 23:00'; Sunset = '00:30'; Theme = 'Dark'; Expected = '2026-06-02 00:30' }
        ) {
            $Result = Get-NextSwitch -Sunrise '07:00' -Sunset $Sunset -Now $Now

            $Result.Theme | Should -Be $Theme
            $Result.Time | Should -Be ([datetime]$Expected)
        }
    }
}
