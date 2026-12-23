if (-not $PSScriptRoot) { $PSScriptRoot = Split-Path $MyInvocation.MyCommand.Path -Parent }

$PSVersion = $PSVersionTable.PSVersion.Major
$Root = "$PSScriptRoot\..\"
$Module = 'Lumos'

if (Get-Module -Name $Module) {
    Remove-Module -Name $Module -Force
}
Import-Module "$Root\$Module" -Force

Describe "Invoke-SystemCtl PS$PSVersion" {

    InModuleScope Lumos {

        BeforeAll {
            # Stands in for the real command, which records exactly what it was passed
            New-Item -Path Function:\ -Name 'systemctl' -Value {
                $Script:SystemCtlArgument = $args
                $global:LASTEXITCODE = $Script:SystemCtlExitCode
            } -Force | Out-Null
        }

        BeforeEach {
            $Script:SystemCtlArgument = $null
            $Script:SystemCtlExitCode = 0
        }

        It 'Should pass a single argument whole' {
            $null = Invoke-SystemCtl -Arguments 'daemon-reload'

            $Script:SystemCtlArgument | Should -Be '--user', 'daemon-reload'
        }

        It 'Should pass several arguments separately' {
            $null = Invoke-SystemCtl -Arguments 'disable', '--now', 'lumos.timer'

            $Script:SystemCtlArgument | Should -Be '--user', 'disable', '--now', 'lumos.timer'
        }

        It 'Should return <Expected> when systemctl exits with <ExitCode>' -ForEach @(
            @{ ExitCode = 0; Expected = $true }
            @{ ExitCode = 3; Expected = $false }
        ) {
            $Script:SystemCtlExitCode = $ExitCode

            Invoke-SystemCtl -Arguments 'is-active', 'lumos.timer' | Should -Be $Expected
        }
    }
}
