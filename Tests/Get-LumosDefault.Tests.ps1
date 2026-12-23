if (-not $PSScriptRoot) { $PSScriptRoot = Split-Path $MyInvocation.MyCommand.Path -Parent }

$PSVersion = $PSVersionTable.PSVersion.Major
$Root = "$PSScriptRoot\..\"
$Module = 'Lumos'

if (Get-Module -Name $Module) {
    Remove-Module -Name $Module -Force
}
Import-Module "$Root\$Module" -Force

Describe "Get-LumosDefault PS$PSVersion" {

    InModuleScope Lumos {

        Context 'When no defaults have been saved' {

            It 'Returns an object rather than $null' {
                $DefaultsPath = Join-Path $TestDrive 'missing-defaults.json'

                $Result = Get-LumosDefault -DefaultsPath $DefaultsPath

                $Result | Should -Not -Be $null
                $Result.Auto | Should -BeNullOrEmpty
            }
        }

        Context 'When defaults have been saved' {

            It 'Returns the saved preferences' {
                $DefaultsPath = Join-Path $TestDrive 'existing-defaults.json'
                [pscustomobject]@{ Auto = $true; DarkWallpaper = 'C:\dark.png' } | ConvertTo-Json | Out-File $DefaultsPath

                $Result = Get-LumosDefault -DefaultsPath $DefaultsPath

                $Result.Auto | Should -Be $true
                $Result.DarkWallpaper | Should -Be 'C:\dark.png'
            }
        }

        Context 'When the defaults file was saved by a different edition of PowerShell' {

            It 'Should read non-English characters saved as <Name>' -ForEach @(
                @{ Name = 'UTF-8 without a byte order mark (PowerShell 7)'; Encoding = [System.Text.UTF8Encoding]::new($false) }
                @{ Name = 'UTF-16 (Windows PowerShell)'; Encoding = [System.Text.Encoding]::Unicode }
            ) {
                $DefaultsPath = Join-Path $TestDrive 'encoded-defaults.json'
                $Wallpaper = "C:\caf$([char]0xE9)\$([char]0x65E5).png"
                $Json = [pscustomobject]@{ DarkWallpaper = $Wallpaper } | ConvertTo-Json
                [System.IO.File]::WriteAllText($DefaultsPath, $Json, $Encoding)

                (Get-LumosDefault -DefaultsPath $DefaultsPath).DarkWallpaper | Should -BeExactly $Wallpaper
            }
        }

        Context 'When the defaults file is not valid' {

            It 'Should warn and return an empty object for content: <Content>' -ForEach @(
                @{ Content = '{bad' }, @{ Content = '' }, @{ Content = '5' }
            ) {
                $DefaultsPath = Join-Path $TestDrive 'invalid-defaults.json'
                Set-Content -Path $DefaultsPath -Value $Content

                $Result = Get-LumosDefault -DefaultsPath $DefaultsPath -WarningVariable Warnings -WarningAction SilentlyContinue

                $Result | Should -BeOfType [pscustomobject]
                @($Result.PSObject.Properties).Count | Should -Be 0
                "$Warnings" | Should -BeLike 'Ignoring the saved defaults*'
            }
        }
    }
}
