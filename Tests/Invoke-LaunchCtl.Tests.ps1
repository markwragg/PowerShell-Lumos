if (-not $PSScriptRoot) { $PSScriptRoot = Split-Path $MyInvocation.MyCommand.Path -Parent }

$PSVersion = $PSVersionTable.PSVersion.Major
$Root = "$PSScriptRoot\..\"
$Module = 'Lumos'

if (Get-Module -Name $Module) {
    Remove-Module -Name $Module -Force
}
Import-Module "$Root\$Module" -Force

Describe "Invoke-LaunchCtl PS$PSVersion" {

    InModuleScope Lumos {

        BeforeAll {
            # These are fixed external paths rather than cmdlets, so functions under those literal names stand
            # in for them. See Invoke-AppleScript.Tests.ps1.
            New-Item -Path Function:\ -Name '/usr/bin/id' -Value { '501' } -Force | Out-Null
            New-Item -Path Function:\ -Name '/bin/launchctl' -Value { $Script:LaunchCtlArgument = $args } -Force | Out-Null
        }

        BeforeEach {
            $Script:LaunchCtlArgument = $null
        }

        It 'Should pass the label to <_> as a single argument' -ForEach 'bootout', 'print' {
            $null = Invoke-LaunchCtl -Action $_ -Label 'io.wragg.lumos'

            $Script:LaunchCtlArgument | Should -Be $_, 'gui/501/io.wragg.lumos'
        }

        It 'Should pass the domain and path to bootstrap' {
            $null = Invoke-LaunchCtl -Action 'bootstrap' -Label 'io.wragg.lumos' -Path '/agents/io.wragg.lumos.plist'

            $Script:LaunchCtlArgument | Should -Be 'bootstrap', 'gui/501', '/agents/io.wragg.lumos.plist'
        }
    }
}
