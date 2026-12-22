if (-not $PSScriptRoot) { $PSScriptRoot = Split-Path $MyInvocation.MyCommand.Path -Parent }

$PSVersion = $PSVersionTable.PSVersion.Major
$Root = "$PSScriptRoot\..\"
$Module = 'Lumos'

if (Get-Module -Name $Module) {
    Remove-Module -Name $Module -Force
}
Import-Module "$Root\$Module" -Force

Describe "Get-LumosImportPath PS$PSVersion" {

    InModuleScope Lumos {

        BeforeAll {
            $LumosFolder = Join-Path $TestDrive 'Lumos'
        }

        It 'Should return the parent of a versioned module folder, so that upgrades are followed' {
            $Path = Join-Path (Join-Path $LumosFolder '4.3.0') 'Lumos.psm1'
            Get-LumosImportPath -ModulePath $Path | Should -Be $LumosFolder
        }

        It 'Should return the path of the module itself when it is not in a versioned folder' {
            $Path = Join-Path $LumosFolder 'Lumos.psm1'
            Get-LumosImportPath -ModulePath $Path | Should -Be $Path
        }

        It 'Should default to the module that is currently loaded' {
            Get-LumosImportPath | Should -Be (Resolve-Path -Path (Join-Path $PSScriptRoot '../Lumos/Lumos.psm1')).Path
        }
    }
}
