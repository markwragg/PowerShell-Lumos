if (-not $PSScriptRoot) { $PSScriptRoot = Split-Path $MyInvocation.MyCommand.Path -Parent }

$PSVersion = $PSVersionTable.PSVersion.Major
$Root = "$PSScriptRoot\..\"
$Module = 'Lumos'

if (Get-Module -Name $Module) {
    Remove-Module -Name $Module -Force
}
Import-Module "$Root\$Module" -Force

Describe "Invoke-PlasmaCommand PS$PSVersion" {

    InModuleScope Lumos {

        BeforeAll {
            # Stands in for the real command, which records exactly what it was passed
            New-Item -Path Function:\ -Name 'plasma-apply-wallpaperimage' -Value {
                $Script:PlasmaArgument = $args
                $global:LASTEXITCODE = $Script:PlasmaExitCode
                'some output'
            } -Force | Out-Null
        }

        BeforeEach {
            $Script:PlasmaArgument = $null
            $Script:PlasmaExitCode = 0
        }

        It 'Should pass the argument whole, and return nothing' {
            $Result = Invoke-PlasmaCommand -Name 'plasma-apply-wallpaperimage' -Argument '/home/me/my pictures/dark.png'

            @($Script:PlasmaArgument).Count | Should -Be 1
            $Script:PlasmaArgument | Should -Be '/home/me/my pictures/dark.png'
            $Result | Should -BeNullOrEmpty
        }

        It 'Should report an error including the output when the command fails' {
            $Script:PlasmaExitCode = 1

            { Invoke-PlasmaCommand -Name 'plasma-apply-wallpaperimage' -Argument '/dark.png' -ErrorAction Stop } |
                Should -Throw 'plasma-apply-wallpaperimage failed: some output'
        }
    }
}
