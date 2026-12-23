if (-not $PSScriptRoot) { $PSScriptRoot = Split-Path $MyInvocation.MyCommand.Path -Parent }

$PSVersion = $PSVersionTable.PSVersion.Major
$Root = "$PSScriptRoot\..\"
$Module = 'Lumos'

if (Get-Module -Name $Module) {
    Remove-Module -Name $Module -Force
}
Import-Module "$Root\$Module" -Force

Describe "Invoke-GSettings PS$PSVersion" {

    InModuleScope Lumos {

        BeforeAll {
            # Stands in for the real command, which records exactly what it was passed
            New-Item -Path Function:\ -Name 'gsettings' -Value { $Script:GSettingsArgument = $args } -Force | Out-Null
        }

        BeforeEach {
            $Script:GSettingsArgument = $null
        }

        It 'Should pass each argument separately' {
            Invoke-GSettings -Arguments 'set', 'org.gnome.desktop.interface', 'color-scheme', 'prefer-dark' -Confirm:$false

            $Script:GSettingsArgument | Should -Be 'set', 'org.gnome.desktop.interface', 'color-scheme', 'prefer-dark'
        }

        It 'Should not call gsettings when -WhatIf is specified' {
            Invoke-GSettings -Arguments 'set', 'a', 'b', 'c' -WhatIf

            $Script:GSettingsArgument | Should -BeNullOrEmpty
        }
    }
}
