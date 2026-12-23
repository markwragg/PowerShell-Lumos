if (-not $PSScriptRoot) { $PSScriptRoot = Split-Path $MyInvocation.MyCommand.Path -Parent }

$PSVersion = $PSVersionTable.PSVersion.Major
$Root = "$PSScriptRoot\..\"
$Module = 'Lumos'

if (Get-Module -Name $Module) {
    Remove-Module -Name $Module -Force
}
Import-Module "$Root\$Module" -Force
Describe "ConvertTo-LaunchdPlist PS$PSVersion" {

    InModuleScope Lumos {

        BeforeAll {
            $Command = "Import-Module '/Users/o''brien/<a> & b'; Invoke-Lumos -Auto"
            $Plist = ConvertTo-LaunchdPlist -Label 'io.wragg.lumos' -Argument '/usr/local/bin/pwsh', '-Command', $Command `
                -Time @{ Hour = 7; Minute = 5 }, @{ Weekday = 0; Hour = 19; Minute = 0 } -RunAtLoad -LogPath '/tmp/a&b.log'
        }

        It 'Should keep each argument intact' {
            $Xml = [xml]($Plist -replace '<!DOCTYPE[^>]*>')

            $Xml.plist.dict.array[0].string | Should -Be '/usr/local/bin/pwsh', '-Command', $Command
        }

        It 'Should include each time' {
            $Text = $Plist -replace '\s'

            $Text | Should -BeLike '*<dict><key>Hour</key><integer>7</integer><key>Minute</key><integer>5</integer></dict>*'
            $Text | Should -BeLike '*<dict><key>Weekday</key><integer>0</integer><key>Hour</key><integer>19</integer>*'
            $Text | Should -BeLike '*<key>RunAtLoad</key><true/>*'
        }

        It 'Should be accepted by plutil' -Skip:(-not (Get-Command 'plutil' -ErrorAction SilentlyContinue)) {
            $Path = Join-Path $TestDrive 'io.wragg.lumos.plist'
            [System.IO.File]::WriteAllText($Path, $Plist)

            $Output = plutil -lint $Path
            $LASTEXITCODE | Should -Be 0 -Because "$Output"
        }
    }
}
