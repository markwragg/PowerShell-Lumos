if (-not $PSScriptRoot) { $PSScriptRoot = Split-Path $MyInvocation.MyCommand.Path -Parent }

$PSVersion = $PSVersionTable.PSVersion.Major
$Root = "$PSScriptRoot\..\"
$Module = 'Lumos'

if (Get-Module -Name $Module) {
    Remove-Module -Name $Module -Force
}
Import-Module "$Root\$Module" -Force
Describe "Get-LinuxDesktop PS$PSVersion" {

    InModuleScope Lumos {

        BeforeAll {
            $OriginalDesktop = $env:XDG_CURRENT_DESKTOP
            Mock Get-Command { $true }
            Mock Get-Process {}
        }

        AfterAll {
            $env:XDG_CURRENT_DESKTOP = $OriginalDesktop
        }

        It 'Should return <Expected> for "<Desktop>"' -ForEach @(
            @{ Desktop = 'KDE'; Expected = 'KDE' }
            @{ Desktop = 'ubuntu:GNOME'; Expected = 'GNOME' }
            @{ Desktop = $null; Expected = 'GNOME' }
        ) {
            $env:XDG_CURRENT_DESKTOP = $Desktop
            Get-LinuxDesktop | Should -Be $Expected
        }

        It 'Should look for Plasma when the desktop is not in the environment' {
            $env:XDG_CURRENT_DESKTOP = $null
            Mock Get-Process { $true } -ParameterFilter { $Name -eq 'plasmashell' }

            Get-LinuxDesktop | Should -Be 'KDE'
        }

        It 'Should throw on <Desktop> without the command needed to change its theme' -ForEach @(
            @{ Desktop = 'KDE'; Expected = '*plasma-apply-colorscheme*' }
            @{ Desktop = 'XFCE'; Expected = '*neither of which was found*' }
        ) {
            $env:XDG_CURRENT_DESKTOP = $Desktop
            Mock Get-Command {}

            { Get-LinuxDesktop } | Should -Throw $Expected
        }
    }
}
