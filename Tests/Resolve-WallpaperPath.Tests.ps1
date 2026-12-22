if (-not $PSScriptRoot) { $PSScriptRoot = Split-Path $MyInvocation.MyCommand.Path -Parent }

$PSVersion = $PSVersionTable.PSVersion.Major
$Root = "$PSScriptRoot\..\"
$Module = 'Lumos'

if (Get-Module -Name $Module) {
    Remove-Module -Name $Module -Force
}
Import-Module "$Root\$Module" -Force

Describe "Resolve-WallpaperPath PS$PSVersion" {

    InModuleScope Lumos {

        BeforeAll {
            $File = Join-Path $TestDrive 'dark.png'
            Set-Content -Path $File -Value 'image'
        }

        It 'Should return a full path as it is' {
            Resolve-WallpaperPath -Path $File | Should -Be $File
        }

        It 'Should resolve a relative path against the current location' {
            Push-Location $TestDrive
            try { Resolve-WallpaperPath -Path './dark.png' | Should -Be $File } finally { Pop-Location }
        }

        It 'Should throw if the file does not exist' {
            { Resolve-WallpaperPath -Path (Join-Path $TestDrive 'missing.png') } | Should -Throw 'Could not find the wallpaper file*'
        }
    }
}
