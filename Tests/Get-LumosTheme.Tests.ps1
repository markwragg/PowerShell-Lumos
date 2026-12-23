if (-not $PSScriptRoot) { $PSScriptRoot = Split-Path $MyInvocation.MyCommand.Path -Parent }

$PSVersion = $PSVersionTable.PSVersion.Major
$Root = "$PSScriptRoot\..\"
$Module = 'Lumos'

if (Get-Module -Name $Module) {
    Remove-Module -Name $Module -Force
}
Import-Module "$Root\$Module" -Force
Describe "Get-LumosTheme PS$PSVersion" {

    InModuleScope Lumos {

        BeforeEach {
            Set-Variable -Name 'IsMacOS' -Value $false -Force -Scope Script
            Set-Variable -Name 'IsLinux' -Value $false -Force -Scope Script
        }

        AfterAll {
            Remove-Variable -Name 'IsMacOS', 'IsLinux' -Scope Script -Force -ErrorAction SilentlyContinue
        }

        It 'Should read the System and Apps themes separately on Windows' {
            Mock Get-ItemProperty { [pscustomobject]@{ SystemUsesLightTheme = 0; AppsUseLightTheme = 1 } }

            Get-LumosTheme | Should -Be 'Dark'
            Get-LumosTheme -Apps | Should -Be 'Light'
        }

        It 'Should return <Expected> for "<DarkMode>" on MacOS' -ForEach @(
            @{ DarkMode = 'true'; Expected = 'Dark' }
            @{ DarkMode = 'false'; Expected = 'Light' }
        ) {
            Set-Variable -Name 'IsMacOS' -Value $true -Force -Scope Script
            $Script:MockDarkMode = $DarkMode
            Mock Invoke-AppleScript { $Script:MockDarkMode }

            Get-LumosTheme | Should -Be $Expected
        }

        It 'Should return <Expected> for <Scheme> on GNOME' -ForEach @(
            @{ Scheme = "'prefer-dark'"; Expected = 'Dark' }
            @{ Scheme = "'default'"; Expected = 'Light' }
        ) {
            Set-Variable -Name 'IsLinux' -Value $true -Force -Scope Script
            $Script:MockScheme = $Scheme
            Mock Get-LinuxDesktop { 'GNOME' }
            Mock Invoke-GSettings { $Script:MockScheme }

            Get-LumosTheme | Should -Be $Expected
        }

        It 'Should use the KDE color scheme on KDE' {
            Set-Variable -Name 'IsLinux' -Value $true -Force -Scope Script
            Mock Get-LinuxDesktop { 'KDE' }
            Mock Get-KdeTheme { 'Dark' }

            Get-LumosTheme | Should -Be 'Dark'
        }
    }
}
