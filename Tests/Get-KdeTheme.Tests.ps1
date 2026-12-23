if (-not $PSScriptRoot) { $PSScriptRoot = Split-Path $MyInvocation.MyCommand.Path -Parent }

$PSVersion = $PSVersionTable.PSVersion.Major
$Root = "$PSScriptRoot\..\"
$Module = 'Lumos'

if (Get-Module -Name $Module) {
    Remove-Module -Name $Module -Force
}
Import-Module "$Root\$Module" -Force
Describe "Get-KdeTheme PS$PSVersion" {

    InModuleScope Lumos {

        BeforeEach {
            $ConfigPath = Join-Path $TestDrive ([guid]::NewGuid())
            $null = New-Item -ItemType Directory -Path (Join-Path $ConfigPath 'kdedefaults') -Force
        }

        It 'Should return <Expected> from <Reason>' -ForEach @(
            @{ Expected = 'Dark'; Reason = 'a dark background'; Settings = '[General]', 'ColorScheme=Nordic', '[Colors:Window]', 'BackgroundNormal=46,52,64' }
            @{ Expected = 'Light'; Reason = 'a light background'; Settings = '[Colors:Window]', 'BackgroundNormal=239,240,241' }
            @{ Expected = 'Dark'; Reason = 'just the scheme name'; Settings = '[General]', 'ColorScheme=BreezeDark' }
            @{ Expected = 'Light'; Reason = 'a dark background elsewhere'; Settings = '[Colors:Selection]', 'BackgroundNormal=0,0,0', '[General]', 'ColorScheme=BreezeLight' }
        ) {
            $Settings | Set-Content (Join-Path $ConfigPath 'kdeglobals')

            Get-KdeTheme -ConfigPath $ConfigPath | Should -Be $Expected
        }

        It 'Should fall back to the global theme, then to Light' {
            Get-KdeTheme -ConfigPath $ConfigPath | Should -Be 'Light'

            '[KDE]', 'SingleClick=false' | Set-Content (Join-Path $ConfigPath 'kdeglobals')
            '[General]', 'ColorScheme=BreezeDark' | Set-Content (Join-Path $ConfigPath 'kdedefaults/kdeglobals')
            Get-KdeTheme -ConfigPath $ConfigPath | Should -Be 'Dark'
        }
    }
}
