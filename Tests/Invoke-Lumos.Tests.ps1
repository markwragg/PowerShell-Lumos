if (-not $PSScriptRoot) { $PSScriptRoot = Split-Path $MyInvocation.MyCommand.Path -Parent }

$PSVersion = $PSVersionTable.PSVersion.Major
$Root = "$PSScriptRoot\..\"
$Module = 'Lumos'

if (Get-Module -Name $Module) {
    Remove-Module -Name $Module -Force
}
Import-Module "$Root\$Module" -Force

Describe "Invoke-Lumos PS$PSVersion" {

    InModuleScope Lumos {

        BeforeAll {

            Mock Get-UserLocation {
                [pscustomobject]@{
                    Latitude  = '123.456'
                    Longitude = '-24.567'
                }
            }

            Mock Set-ItemProperty {}

            # Default fallback for calls that don't match the more specific filter below (e.g. the Office
            # identity 'Data' lookup), so real registry state on the machine running the tests can't leak in.
            Mock Get-ItemProperty {}

            # Returns a value that never matches the computed theme (0 or 1), so existing tests exercise the
            # "theme needs to change" path by default. Tests for the "already applied" skip path override this.
            Mock Get-ItemProperty {
                [pscustomobject]@{
                    SystemUsesLightTheme = 99
                    AppsUseLightTheme    = 99
                }
            } -ParameterFilter { $Name -eq 'SystemUsesLightTheme' -or $Name -eq 'AppsUseLightTheme' }

            Mock Set-Wallpaper {}

            Mock Stop-Process {}

            Mock Send-SettingChangeMessage {}

            Mock Invoke-AppleScript {}

            Mock Invoke-GSettings {}

            Mock Get-Command { $true } -ParameterFilter { $Name -eq 'gsettings' }
            Mock Get-Command { $true } -ParameterFilter { $Name -eq 'plasma-apply-colorscheme' }

            # Pretend to be on GNOME unless a test says otherwise, whatever desktop the tests are running on
            $OriginalDesktop = $env:XDG_CURRENT_DESKTOP
            $env:XDG_CURRENT_DESKTOP = 'GNOME'

            Mock Invoke-PlasmaCommand {}

            Mock Write-Error {}

            # Default: no saved preference for any parameter, so Invoke-Lumos's own built-in default (-Value)
            # applies - keeps every other context in this file deterministic regardless of whether the real
            # $HOME/.lumos/Lumos.defaults.json happens to exist on the machine running these tests. The
            # "saved defaults" context below overrides this to verify a saved preference actually gets used.
            Mock Get-LumosDefaultValue { $Value }
            Mock Get-LumosDefault { [pscustomobject]@{} }

            # The wallpapers used in this file don't exist. Resolve-WallpaperPath has its own tests.
            Mock Resolve-WallpaperPath { $Path }
        }

        # Pins the simulated platform to Windows before every test in this file, so the "default"
        # contexts below exercise the Windows branch regardless of which real OS the CI runner is -
        # without this, they only passed by coincidence of running on a Windows agent. The "on MacOS"
        # / "on Linux" contexts override these in their own (later-running) BeforeEach as needed.
        #
        # Scoped to Script (the Lumos module's own top-level scope, since we're inside InModuleScope),
        # not Global - Invoke-Lumos resolves $IsMacOS/$IsLinux through its module's scope chain, so a
        # Script-scoped shadow is enough to fool it. Overwriting the real Global automatic variables
        # instead would also fool Pester's own internal OS detection (used to build failure reports),
        # so any test throwing while that override was active would crash Pester's own error handling
        # instead of reporting the test's real failure.
        BeforeEach {
            Set-Variable -Name 'IsMacOS' -Value $false -Force -Scope Script
            Set-Variable -Name 'IsLinux' -Value $false -Force -Scope Script

            # Also shadows $PSVersionTable with a version safely past the MacOS ">= 7.3" gate below, so the
            # "on MacOS" contexts pass regardless of which real PowerShell edition/version is actually
            # running this test file (e.g. Windows PowerShell 5.1, which would otherwise fail that gate for
            # real). The dedicated "PowerShell version older than 7.3" context overrides this back down in
            # its own (later-running) BeforeEach to specifically exercise that gate.
            Set-Variable -Name 'PSVersionTable' -Value @{ PSVersion = [Version]'7.6'; PSEdition = 'Core' } -Force -Scope Script
        }

        AfterAll {
            $env:XDG_CURRENT_DESKTOP = $OriginalDesktop
            Remove-Variable -Name 'IsMacOS' -Scope Script -Force -ErrorAction SilentlyContinue
            Remove-Variable -Name 'IsLinux' -Scope Script -Force -ErrorAction SilentlyContinue
            Remove-Variable -Name 'PSVersionTable' -Scope Script -Force -ErrorAction SilentlyContinue
        }

        Context 'Invoke-Lumos -Light' {

            BeforeEach {
                $InvokeLumos = Invoke-Lumos -Light
            }

            It 'Should return null' {
                $InvokeLumos | Should -Be $null
            }

            It 'Should call Get-Userlocation 0 times' {
                Should -Invoke Get-UserLocation -Times 0 -Exactly
            }

            It 'Should call Set-ItemProperty 2 times' {
                Should -Invoke Set-ItemProperty -Times 2 -Exactly
            }

            It 'Should call Set-Wallpaper 0 times' {
                Should -Invoke Set-Wallpaper -Times 0 -Exactly
            }

            It 'Should broadcast a WM_SETTINGCHANGE message so the taskbar picks up the theme change' {
                Should -Invoke Send-SettingChangeMessage -Times 1 -Exactly
                Should -Invoke Stop-Process -Times 0 -Exactly
            }
        }

        Context 'Invoke-Lumos -Dark' {

            BeforeEach {
                $InvokeLumos = Invoke-Lumos -Dark
            }

            It 'Should return null' {
                $InvokeLumos | Should -Be $null
            }

            It 'Should call Get-Userlocation 1 time' {
                Should -Invoke Get-UserLocation -Times 0 -Exactly
            }

            It 'Should call Set-ItemProperty 2 times' {
                Should -Invoke Set-ItemProperty -Times 2 -Exactly
            }

            It 'Should call Set-Wallpaper 0 times' {
                Should -Invoke Set-Wallpaper -Times 0 -Exactly
            }

            It 'Should broadcast a WM_SETTINGCHANGE message so the taskbar picks up the theme change' {
                Should -Invoke Send-SettingChangeMessage -Times 1 -Exactly
                Should -Invoke Stop-Process -Times 0 -Exactly
            }
        }

        Context 'Invoke-Lumos -Dark -RestartExplorer' {

            BeforeEach {
                $InvokeLumos = Invoke-Lumos -Dark -RestartExplorer
            }

            It 'Should return null' {
                $InvokeLumos | Should -Be $null
            }

            It 'Should restart Explorer instead of broadcasting a WM_SETTINGCHANGE message' {
                Should -Invoke Stop-Process -Times 1 -Exactly -ParameterFilter {
                    $ProcessName -eq 'explorer'
                }
                Should -Invoke Send-SettingChangeMessage -Times 0 -Exactly
            }
        }

        Context 'Invoke-Lumos -Dark -RestartExplorer when the System theme is already Dark' {

            BeforeEach {
                Mock Get-ItemProperty {
                    [pscustomobject]@{
                        SystemUsesLightTheme = 0
                        AppsUseLightTheme    = 0
                    }
                } -ParameterFilter { $Name -eq 'SystemUsesLightTheme' -or $Name -eq 'AppsUseLightTheme' }

                $InvokeLumos = Invoke-Lumos -Dark -RestartExplorer
            }

            It 'Should still restart Explorer, since -RestartExplorer was specified explicitly' {
                Should -Invoke Stop-Process -Times 1 -Exactly -ParameterFilter {
                    $ProcessName -eq 'explorer'
                }
                Should -Invoke Send-SettingChangeMessage -Times 0 -Exactly
            }
        }

        Context 'Invoke-Lumos -Light -ExcludeApps' {

            BeforeEach {
                $InvokeLumos = Invoke-Lumos -Light -ExcludeApps
            }

            It 'Should return null' {
                $InvokeLumos | Should -Be $null
            }

            It 'Should call Get-Userlocation 0 times' {
                Should -Invoke Get-UserLocation -Times 0 -Exactly
            }

            It 'Should call Set-ItemProperty 1 time' {
                Should -Invoke Set-ItemProperty -Times 1 -Exactly
            }

            It 'Should call Set-Wallpaper 0 times' {
                Should -Invoke Set-Wallpaper -Times 0 -Exactly
            }

            It 'Should still broadcast a WM_SETTINGCHANGE message, since the System theme was still set' {
                Should -Invoke Send-SettingChangeMessage -Times 1 -Exactly
                Should -Invoke Stop-Process -Times 0 -Exactly
            }
        }

        Context 'Invoke-Lumos -Dark -DarkWallpaper c:\some\wallpaper.png' {

            BeforeEach {
                $InvokeLumos = Invoke-Lumos -Dark -DarkWallpaper 'c:\some\wallpaper.png'
            }

            It 'Should return null' {
                $InvokeLumos | Should -Be $null
            }

            It 'Should call Get-Userlocation 0 times' {
                Should -Invoke Get-UserLocation -Times 0 -Exactly
            }

            It 'Should call Set-ItemProperty 2 times' {
                Should -Invoke Set-ItemProperty -Times 2 -Exactly
            }

            It 'Should call Set-Wallpaper 1 times' {
                Should -Invoke Set-Wallpaper -Times 1 -Exactly
            }

            It 'Should broadcast a WM_SETTINGCHANGE message so the taskbar picks up the theme change' {
                Should -Invoke Send-SettingChangeMessage -Times 1 -Exactly
                Should -Invoke Stop-Process -Times 0 -Exactly
            }
        }

        Context 'Invoke-Lumos -Light -LightWallpaper c:\some\wallpaper.png' {

            BeforeEach {
                $InvokeLumos = Invoke-Lumos -Light -LightWallpaper 'c:\some\wallpaper.png'
            }

            It 'Should return null' {
                $InvokeLumos | Should -Be $null
            }

            It 'Should call Get-Userlocation 0 times' {
                Should -Invoke Get-UserLocation -Times 0 -Exactly
            }

            It 'Should call Set-ItemProperty 2 times' {
                Should -Invoke Set-ItemProperty -Times 2 -Exactly
            }

            It 'Should call Set-Wallpaper 1 times' {
                Should -Invoke Set-Wallpaper -Times 1 -Exactly
            }

            It 'Should broadcast a WM_SETTINGCHANGE message so the taskbar picks up the theme change' {
                Should -Invoke Send-SettingChangeMessage -Times 1 -Exactly
                Should -Invoke Stop-Process -Times 0 -Exactly
            }
        }


        Context "Invoke-Lumos 'Dark' (positional -Mode)" {

            BeforeEach {
                $InvokeLumos = Invoke-Lumos 'Dark'
            }

            It 'Should return null' {
                $InvokeLumos | Should -Be $null
            }

            It 'Should call Get-Userlocation 0 times' {
                Should -Invoke Get-UserLocation -Times 0 -Exactly
            }

            It 'Should set the Dark theme, same as -Dark' {
                Should -Invoke Set-ItemProperty -Times 1 -Exactly -ParameterFilter {
                    $Name -eq 'SystemUsesLightTheme' -and $Value -eq 0
                }
                Should -Invoke Set-ItemProperty -Times 1 -Exactly -ParameterFilter {
                    $Name -eq 'AppsUseLightTheme' -and $Value -eq 0
                }
            }
        }

        Context "Invoke-Lumos -Mode 'Light' (named)" {

            BeforeEach {
                $InvokeLumos = Invoke-Lumos -Mode 'Light'
            }

            It 'Should return null' {
                $InvokeLumos | Should -Be $null
            }

            It 'Should set the Light theme, same as -Light' {
                Should -Invoke Set-ItemProperty -Times 1 -Exactly -ParameterFilter {
                    $Name -eq 'SystemUsesLightTheme' -and $Value -eq 1
                }
                Should -Invoke Set-ItemProperty -Times 1 -Exactly -ParameterFilter {
                    $Name -eq 'AppsUseLightTheme' -and $Value -eq 1
                }
            }
        }

        Context "Invoke-Lumos 'dark' (lowercase positional -Mode)" {

            BeforeEach {
                $InvokeLumos = Invoke-Lumos 'dark'
            }

            It 'Should still resolve to the Dark theme, since -Mode is case-insensitive' {
                Should -Invoke Set-ItemProperty -Times 1 -Exactly -ParameterFilter {
                    $Name -eq 'SystemUsesLightTheme' -and $Value -eq 0
                }
            }
        }

        Context "Invoke-Lumos 'Auto' (positional -Mode)" {

            BeforeEach {
                Mock Get-LocalDaylight {
                    [pscustomobject]@{
                        Sunrise = (Get-Date).AddHours(-1)
                        Sunset  = (Get-Date).AddHours(1)
                    }
                }

                $InvokeLumos = Invoke-Lumos 'Auto'
            }

            It 'Should return null' {
                $InvokeLumos | Should -Be $null
            }

            It 'Should look up the current location and daylight times, as if -Auto had been specified' {
                Should -Invoke Get-UserLocation -Times 1 -Exactly
                Should -Invoke Get-LocalDaylight -Times 1 -Exactly
            }

            It 'Should set the Light theme, since it is currently between sunrise and sunset' {
                Should -Invoke Set-ItemProperty -Times 1 -Exactly -ParameterFilter {
                    $Name -eq 'SystemUsesLightTheme' -and $Value -eq 1
                }
            }
        }

        Context "Invoke-Lumos 'Purple' (invalid -Mode value)" {

            It 'Should throw, since Purple is not a valid -Mode value' {
                { Invoke-Lumos 'Purple' } | Should -Throw
            }

            It 'Should not set either theme value' {
                { Invoke-Lumos 'Purple' } | Should -Throw
                Should -Invoke Set-ItemProperty -Times 0 -Exactly
            }
        }

        Context "Invoke-Lumos -Dark -Mode 'Light' (switch and -Mode both specified)" {

            It 'Should throw, since -Dark and -Mode belong to different parameter sets' {
                { Invoke-Lumos -Dark -Mode 'Light' } | Should -Throw
            }
        }

        Context 'Invoke-Lumos -Auto when it is currently daytime' {

            BeforeEach {
                # Get-LocalDaylight calls a live external API (sunrise-sunset.org) - mocking it here avoids
                # that network dependency in tests and makes which theme gets applied deterministic, rather
                # than depending on the real time of day wherever/whenever these tests happen to run.
                Mock Get-LocalDaylight {
                    [pscustomobject]@{
                        Sunrise = (Get-Date).AddHours(-1)
                        Sunset  = (Get-Date).AddHours(1)
                    }
                }

                $InvokeLumos = Invoke-Lumos -Auto
            }

            It 'Should return null' {
                $InvokeLumos | Should -Be $null
            }

            It 'Should call Get-Userlocation 1 time' {
                Should -Invoke Get-UserLocation -Times 1 -Exactly
            }

            It 'Should set the Light theme, since it is currently between sunrise and sunset' {
                Should -Invoke Set-ItemProperty -Times 1 -Exactly -ParameterFilter {
                    $Name -eq 'SystemUsesLightTheme' -and $Value -eq 1
                }
            }

            It 'Should call Set-ItemProperty 2 times' {
                Should -Invoke Set-ItemProperty -Times 2 -Exactly
            }

            It 'Should call Set-Wallpaper 0 times' {
                Should -Invoke Set-Wallpaper -Times 0 -Exactly
            }

            It 'Should broadcast a WM_SETTINGCHANGE message so the taskbar picks up the theme change' {
                Should -Invoke Send-SettingChangeMessage -Times 1 -Exactly
                Should -Invoke Stop-Process -Times 0 -Exactly
            }
        }

        Context 'Invoke-Lumos -Auto when it is currently night' {

            BeforeEach {
                Mock Get-LocalDaylight {
                    [pscustomobject]@{
                        Sunrise = (Get-Date).AddHours(1)
                        Sunset  = (Get-Date).AddHours(2)
                    }
                }

                $InvokeLumos = Invoke-Lumos -Auto
            }

            It 'Should return null' {
                $InvokeLumos | Should -Be $null
            }

            It 'Should set the Dark theme, since it is not currently between sunrise and sunset' {
                Should -Invoke Set-ItemProperty -Times 1 -Exactly -ParameterFilter {
                    $Name -eq 'SystemUsesLightTheme' -and $Value -eq 0
                }
            }
        }

        Context 'Invoke-Lumos -Auto with Get-UserLocation returning null' {

            BeforeAll {
                Mock Get-UserLocation {}
            }

            It 'Should throw "Could not get sunrise/sunset data for the current user and call Get-UserLocation 1 time"' {
                { Invoke-Lumos -Auto } | Should -Throw 'Could not get sunrise/sunset data for the current user.'

                Should -Invoke Get-UserLocation -Times 1 -Exactly
            }
        }

        Context 'Invoke-Lumos with no switches, when the System theme is currently Dark' {

            BeforeEach {
                Mock Get-ItemProperty {
                    [pscustomobject]@{
                        SystemUsesLightTheme = 0
                        AppsUseLightTheme    = 0
                    }
                } -ParameterFilter { $Name -eq 'SystemUsesLightTheme' -or $Name -eq 'AppsUseLightTheme' }

                $InvokeLumos = Invoke-Lumos
            }

            It 'Should return null' {
                $InvokeLumos | Should -Be $null
            }

            It 'Should not look up the user location' {
                Should -Invoke Get-UserLocation -Times 0 -Exactly
            }

            It 'Should toggle to the Light theme, since Dark is currently active' {
                Should -Invoke Set-ItemProperty -Times 1 -Exactly -ParameterFilter {
                    $Name -eq 'SystemUsesLightTheme' -and $Value -eq 1
                }
                Should -Invoke Set-ItemProperty -Times 1 -Exactly -ParameterFilter {
                    $Name -eq 'AppsUseLightTheme' -and $Value -eq 1
                }
            }
        }

        Context 'Invoke-Lumos with no switches, when the System theme is currently Light' {

            BeforeEach {
                Mock Get-ItemProperty {
                    [pscustomobject]@{
                        SystemUsesLightTheme = 1
                        AppsUseLightTheme    = 1
                    }
                } -ParameterFilter { $Name -eq 'SystemUsesLightTheme' -or $Name -eq 'AppsUseLightTheme' }

                $InvokeLumos = Invoke-Lumos
            }

            It 'Should toggle to the Dark theme, since Light is currently active' {
                Should -Invoke Set-ItemProperty -Times 1 -Exactly -ParameterFilter {
                    $Name -eq 'SystemUsesLightTheme' -and $Value -eq 0
                }
                Should -Invoke Set-ItemProperty -Times 1 -Exactly -ParameterFilter {
                    $Name -eq 'AppsUseLightTheme' -and $Value -eq 0
                }
            }
        }

        Context 'Invoke-Lumos -Dark -ExcludeSystem' {

            BeforeEach {
                $InvokeLumos = Invoke-Lumos -Dark -ExcludeSystem
            }

            It 'Should return null' {
                $InvokeLumos | Should -Be $null
            }

            It 'Should only set the Apps theme, not the System theme' {
                Should -Invoke Set-ItemProperty -Times 1 -Exactly -ParameterFilter {
                    $Name -eq 'AppsUseLightTheme'
                }
                Should -Invoke Set-ItemProperty -Times 0 -Exactly -ParameterFilter {
                    $Name -eq 'SystemUsesLightTheme'
                }
            }

            It 'Should still broadcast a WM_SETTINGCHANGE message, so running apps pick up the change' {
                Should -Invoke Send-SettingChangeMessage -Times 1 -Exactly
                Should -Invoke Stop-Process -Times 0 -Exactly
            }
        }

        Context 'Invoke-Lumos -Dark when the System and Apps theme are already Dark' {

            BeforeEach {
                Mock Get-ItemProperty {
                    [pscustomobject]@{
                        SystemUsesLightTheme = 0
                        AppsUseLightTheme    = 0
                    }
                } -ParameterFilter { $Name -eq 'SystemUsesLightTheme' -or $Name -eq 'AppsUseLightTheme' }

                $InvokeLumos = Invoke-Lumos -Dark
            }

            It 'Should return null' {
                $InvokeLumos | Should -Be $null
            }

            It 'Should not set either theme value, since both already match' {
                Should -Invoke Set-ItemProperty -Times 0 -Exactly
            }

            It 'Should not broadcast a WM_SETTINGCHANGE message, since the System theme did not change' {
                Should -Invoke Send-SettingChangeMessage -Times 0 -Exactly
                Should -Invoke Stop-Process -Times 0 -Exactly
            }
        }

        Context 'Invoke-Lumos -Dark when only the System theme is already Dark' {

            BeforeEach {
                Mock Get-ItemProperty {
                    [pscustomobject]@{
                        SystemUsesLightTheme = 0
                        AppsUseLightTheme    = 99
                    }
                } -ParameterFilter { $Name -eq 'SystemUsesLightTheme' -or $Name -eq 'AppsUseLightTheme' }

                $InvokeLumos = Invoke-Lumos -Dark
            }

            It 'Should only set the Apps theme' {
                Should -Invoke Set-ItemProperty -Times 1 -Exactly -ParameterFilter {
                    $Name -eq 'AppsUseLightTheme'
                }
            }

            It 'Should broadcast a WM_SETTINGCHANGE message, so running apps pick up the change' {
                Should -Invoke Send-SettingChangeMessage -Times 1 -Exactly
                Should -Invoke Stop-Process -Times 0 -Exactly
            }
        }

        Context 'Invoke-Lumos -Dark -ExcludeSystem -ExcludeApps' {

            BeforeEach {
                $InvokeLumos = Invoke-Lumos -Dark -ExcludeSystem -ExcludeApps
            }

            It 'Should return null' {
                $InvokeLumos | Should -Be $null
            }

            It 'Should not set either theme value' {
                Should -Invoke Set-ItemProperty -Times 0 -Exactly
            }

            It 'Should not broadcast a WM_SETTINGCHANGE message, since nothing changed' {
                Should -Invoke Send-SettingChangeMessage -Times 0 -Exactly
                Should -Invoke Stop-Process -Times 0 -Exactly
            }
        }

        Context 'Invoke-Lumos using a saved -Auto default, with no Dark/Light/Auto switch specified' {

            BeforeEach {
                Mock Get-LumosDefaultValue {
                    if ($Name -eq 'Auto') { $true } else { $Value }
                }

                Mock Get-LocalDaylight {
                    [pscustomobject]@{
                        Sunrise = (Get-Date).AddHours(-1)
                        Sunset  = (Get-Date).AddHours(1)
                    }
                }

                $InvokeLumos = Invoke-Lumos
            }

            It 'Should return null' {
                $InvokeLumos | Should -Be $null
            }

            It 'Should look up the current location and daylight times, as if -Auto had been specified' {
                Should -Invoke Get-UserLocation -Times 1 -Exactly
                Should -Invoke Get-LocalDaylight -Times 1 -Exactly
            }
        }

        Context 'Invoke-Lumos using saved defaults for -ExcludeSystem, -ExcludeApps and -DarkWallpaper' {

            BeforeEach {
                Mock Get-LumosDefaultValue {
                    switch ($Name) {
                        'ExcludeSystem' { $true }
                        'ExcludeApps' { $true }
                        'DarkWallpaper' { 'c:\default-dark.png' }
                        default { $Value }
                    }
                }

                $InvokeLumos = Invoke-Lumos -Dark
            }

            It 'Should return null' {
                $InvokeLumos | Should -Be $null
            }

            It 'Should not set either theme value, since both were excluded by the saved defaults' {
                Should -Invoke Set-ItemProperty -Times 0 -Exactly
            }

            It 'Should set the wallpaper saved as the default for -DarkWallpaper' {
                Should -Invoke Set-Wallpaper -Times 1 -Exactly -ParameterFilter {
                    $Image -eq 'c:\default-dark.png'
                }
            }
        }

        Context 'Invoke-Lumos with an explicit parameter overriding a saved default' {

            BeforeEach {
                Mock Get-LumosDefaultValue {
                    if ($Name -eq 'ExcludeSystem') { $true } else { $Value }
                }

                $InvokeLumos = Invoke-Lumos -Dark -ExcludeSystem:$false
            }

            It 'Should still set the System theme, since -ExcludeSystem:$false was specified explicitly' {
                Should -Invoke Set-ItemProperty -Times 1 -Exactly -ParameterFilter {
                    $Name -eq 'SystemUsesLightTheme'
                }
            }
        }

        # -IncludeOfficeProPlus exercises Set-ItemProperty's registry-provider-only "-Type" dynamic
        # parameter, which only exists once a real Windows registry provider is loaded - Pester's mock
        # proxy is built by reflecting on the real cmdlet, so on non-Windows it has no "-Type" to accept.
        # Invoke-Lumos.ps1 itself already documents -IncludeOfficeProPlus as Windows-only (it writes an
        # error for it on MacOS), so this and the next two contexts only run on Windows - same guard
        # Register-LumosScheduledTask.Tests.ps1 uses, checked inline rather than via an outer-scope
        # variable, since this Context lives inside InModuleScope, which runs in the module's own session
        # state and can't see variables set in the test script's scope above.
        Context 'Invoke-Lumos -Dark -IncludeOfficeProPlus' -Skip:(-not ($PSVersionTable.PSEdition -eq 'Desktop' -or $IsWindows)) {

            BeforeEach {
                # Default for the Office Identities registry key, so a real Office installation on the
                # machine running these tests can't leak in and make Get-ChildItem/Get-ItemProperty below
                # run for real instead of against the mocks.
                Mock Test-Path { $false }

                $InvokeLumos = Invoke-Lumos -Dark -IncludeOfficeProPlus
            }

            It 'Should return null' {
                $InvokeLumos | Should -Be $null
            }

            It 'Should set the Office theme to the dark value' {
                Should -Invoke Set-ItemProperty -Times 1 -Exactly -ParameterFilter {
                    $Name -eq 'UI Theme' -and $Value -eq 4
                }
            }
        }

        Context 'Invoke-Lumos -Dark -IncludeOfficeProPlus with a signed-in Office identity' -Skip:(-not ($PSVersionTable.PSEdition -eq 'Desktop' -or $IsWindows)) {

            BeforeEach {
                Mock Test-Path { $false }

                Mock Test-Path { $true } -ParameterFilter {
                    $Path -like '*\Roaming\Identities\'
                }

                Mock Get-ChildItem {
                    [pscustomobject]@{ Name = 'HKEY_CURRENT_USER\Software\Microsoft\Office\16.0\Common\Roaming\Identities\{Some-Guid}' }
                } -ParameterFilter { $Path -like '*\Roaming\Identities\' }

                Mock Get-ItemProperty {
                    [pscustomobject]@{ Data = [byte[]](0, 0, 0, 0) }
                } -ParameterFilter { $Name -eq 'Data' }

                $InvokeLumos = Invoke-Lumos -Dark -IncludeOfficeProPlus
            }

            It 'Should update the signed-in identity to match the Office theme value' {
                Should -Invoke Set-ItemProperty -Times 1 -Exactly -ParameterFilter {
                    $Name -eq 'Data' -and $Path -like '*Identities*'
                }
            }
        }

        Context 'Invoke-Lumos -Light -IncludeOfficeProPlus with O365ProPlus installed' -Skip:(-not ($PSVersionTable.PSEdition -eq 'Desktop' -or $IsWindows)) {

            BeforeEach {
                # Default for every other Test-Path call (e.g. the Office Identities registry key), so it behaves
                # as if no Office identity is signed in, same as a machine with no Office installed.
                Mock Test-Path { $false }

                Mock Test-Path { $true } -ParameterFilter {
                    $Path -like '*O365ProPlusRetail*'
                }

                $InvokeLumos = Invoke-Lumos -Light -IncludeOfficeProPlus
            }

            It 'Should set the Office theme to the O365ProPlus light value' {
                Should -Invoke Set-ItemProperty -Times 1 -Exactly -ParameterFilter {
                    $Name -eq 'UI Theme' -and $Value -eq 5
                }
            }
        }

        Context 'Invoke-Lumos -Light -IncludeOfficeProPlus without O365ProPlus installed' -Skip:(-not ($PSVersionTable.PSEdition -eq 'Desktop' -or $IsWindows)) {

            BeforeEach {
                # Default for every Test-Path call, including the Office Identities registry key check.
                Mock Test-Path { $false }

                $InvokeLumos = Invoke-Lumos -Light -IncludeOfficeProPlus
            }

            It 'Should set the Office theme to the default light value' {
                Should -Invoke Set-ItemProperty -Times 1 -Exactly -ParameterFilter {
                    $Name -eq 'UI Theme' -and $Value -eq 0
                }
            }
        }

        Context 'Invoke-Lumos on MacOS with a PowerShell version older than 7.3' {

            BeforeEach {
                Set-Variable -Name 'IsMacOS' -Value $true -Force -Scope Script

                # Shadows the automatic $PSVersionTable variable at the module's own script scope (we're
                # inside InModuleScope), so Invoke-Lumos's version check sees an old version without
                # touching the real, global $PSVersionTable that Pester and everything else relies on.
                Set-Variable -Name 'PSVersionTable' -Value @{ PSVersion = [Version]'7.2' } -Force -Scope Script
            }

            AfterEach {
                Remove-Variable -Name 'PSVersionTable' -Force -Scope Script -ErrorAction SilentlyContinue
            }

            It 'Should throw, since older PowerShell versions pass the AppleScript commands through incorrectly' {
                { Invoke-Lumos -Dark } | Should -Throw 'Lumos requires PowerShell 7.3 or later on MacOS*'
            }

            It 'Should not call AppleScript' {
                { Invoke-Lumos -Dark } | Should -Throw
                Should -Invoke Invoke-AppleScript -Times 0 -Exactly
            }
        }

        Context 'Invoke-Lumos -Dark on MacOS' {

            BeforeEach {
                Set-Variable -Name 'IsMacOS' -Value $true -Force -Scope Script

                $InvokeLumos = Invoke-Lumos -Dark
            }

            It 'Should return null' {
                $InvokeLumos | Should -Be $null
            }

            It 'Should not look up the user location' {
                Should -Invoke Get-UserLocation -Times 0 -Exactly
            }

            It 'Should switch to dark mode via AppleScript' {
                Should -Invoke Invoke-AppleScript -Times 1 -Exactly -ParameterFilter {
                    $Command -eq 'tell application "System Events" to tell appearance preferences to set dark mode to true'
                }
            }

            It 'Should not touch the Windows registry' {
                Should -Invoke Set-ItemProperty -Times 0 -Exactly
            }

            It 'Should not restart Explorer or broadcast a WM_SETTINGCHANGE message, since MacOS has no such concept' {
                Should -Invoke Send-SettingChangeMessage -Times 0 -Exactly
                Should -Invoke Stop-Process -Times 0 -Exactly
            }
        }

        Context 'Invoke-Lumos -Light on MacOS' {

            BeforeEach {
                Set-Variable -Name 'IsMacOS' -Value $true -Force -Scope Script

                $InvokeLumos = Invoke-Lumos -Light
            }

            It 'Should switch to light mode via AppleScript' {
                Should -Invoke Invoke-AppleScript -Times 1 -Exactly -ParameterFilter {
                    $Command -eq 'tell application "System Events" to tell appearance preferences to set dark mode to false'
                }
            }
        }

        Context 'Invoke-Lumos on MacOS with no -Dark or -Light switch' {

            BeforeEach {
                Set-Variable -Name 'IsMacOS' -Value $true -Force -Scope Script
            }

            It 'Should not look up the user location' {
                Invoke-Lumos

                Should -Invoke Get-UserLocation -Times 0 -Exactly
            }

            It 'Should toggle to <Expected> when dark mode is <DarkMode>' -ForEach @(
                @{ DarkMode = 'true'; Expected = 'false' }
                @{ DarkMode = 'false'; Expected = 'true' }
            ) {
                $Script:MockDarkMode = $DarkMode
                $Script:ExpectedCommand = "*set dark mode to $Expected"
                Mock Invoke-AppleScript { $Script:MockDarkMode } -ParameterFilter { $Command -like '*get dark mode' }

                Invoke-Lumos

                Should -Invoke Invoke-AppleScript -Times 1 -Exactly -ParameterFilter { $Command -like $Script:ExpectedCommand }
            }
        }

        Context 'Invoke-Lumos -Dark -DarkWallpaper on MacOS' {

            BeforeEach {
                Set-Variable -Name 'IsMacOS' -Value $true -Force -Scope Script

                $InvokeLumos = Invoke-Lumos -Dark -DarkWallpaper 'c:\some\wallpaper.png'
            }

            It 'Should call AppleScript twice: once for the theme, once for the wallpaper' {
                Should -Invoke Invoke-AppleScript -Times 2 -Exactly
            }

            It 'Should set the wallpaper via AppleScript' {
                Should -Invoke Invoke-AppleScript -Times 1 -Exactly -ParameterFilter {
                    $Command -eq 'tell application "System Events" to tell current desktop to set picture to "c:\\some\\wallpaper.png"'
                }
            }

            It 'Should not call the Windows-only Set-Wallpaper function' {
                Should -Invoke Set-Wallpaper -Times 0 -Exactly
            }
        }

        Context 'Invoke-Lumos -Dark -ExcludeSystem -ExcludeApps -IncludeOfficeProPlus on MacOS' {

            BeforeEach {
                Set-Variable -Name 'IsMacOS' -Value $true -Force -Scope Script

                $InvokeLumos = Invoke-Lumos -Dark -ExcludeSystem -ExcludeApps -IncludeOfficeProPlus
            }

            It 'Should warn that each Windows-only switch is unsupported on MacOS' {
                Should -Invoke Write-Error -Times 3 -Exactly
            }
        }

        Context 'Invoke-Lumos -Dark on Linux' {

            BeforeEach {
                Set-Variable -Name 'IsLinux' -Value $true -Force -Scope Script

                $InvokeLumos = Invoke-Lumos -Dark
            }

            It 'Should return null' {
                $InvokeLumos | Should -Be $null
            }

            It 'Should not look up the user location' {
                Should -Invoke Get-UserLocation -Times 0 -Exactly
            }

            It 'Should switch to dark mode via gsettings' {
                Should -Invoke Invoke-GSettings -Times 1 -Exactly -ParameterFilter {
                    ($Arguments -join ' ') -eq 'set org.gnome.desktop.interface color-scheme prefer-dark'
                }
            }

            It 'Should not touch the Windows registry or call AppleScript' {
                Should -Invoke Set-ItemProperty -Times 0 -Exactly
                Should -Invoke Invoke-AppleScript -Times 0 -Exactly
            }
        }

        Context 'Invoke-Lumos -Light on Linux' {

            BeforeEach {
                Set-Variable -Name 'IsLinux' -Value $true -Force -Scope Script

                $InvokeLumos = Invoke-Lumos -Light
            }

            It 'Should switch to light mode via gsettings' {
                Should -Invoke Invoke-GSettings -Times 1 -Exactly -ParameterFilter {
                    ($Arguments -join ' ') -eq 'set org.gnome.desktop.interface color-scheme prefer-light'
                }
            }
        }

        Context 'Invoke-Lumos on Linux with no -Dark or -Light switch, when the color-scheme is currently prefer-dark' {

            BeforeEach {
                Set-Variable -Name 'IsLinux' -Value $true -Force -Scope Script

                Mock Invoke-GSettings {
                    "'prefer-dark'`n"
                } -ParameterFilter { ($Arguments -join ' ') -eq 'get org.gnome.desktop.interface color-scheme' }

                $InvokeLumos = Invoke-Lumos
            }

            It 'Should not look up the user location' {
                Should -Invoke Get-UserLocation -Times 0 -Exactly
            }

            It 'Should toggle to the Light theme, since Dark is currently active' {
                Should -Invoke Invoke-GSettings -Times 1 -Exactly -ParameterFilter {
                    ($Arguments -join ' ') -eq 'set org.gnome.desktop.interface color-scheme prefer-light'
                }
            }
        }

        Context 'Invoke-Lumos on Linux with no -Dark or -Light switch, when the color-scheme is currently prefer-light' {

            BeforeEach {
                Set-Variable -Name 'IsLinux' -Value $true -Force -Scope Script

                Mock Invoke-GSettings {
                    "'prefer-light'`n"
                } -ParameterFilter { ($Arguments -join ' ') -eq 'get org.gnome.desktop.interface color-scheme' }

                $InvokeLumos = Invoke-Lumos
            }

            It 'Should toggle to the Dark theme, since Light is currently active' {
                Should -Invoke Invoke-GSettings -Times 1 -Exactly -ParameterFilter {
                    ($Arguments -join ' ') -eq 'set org.gnome.desktop.interface color-scheme prefer-dark'
                }
            }
        }

        Context 'Invoke-Lumos -Dark -DarkWallpaper on Linux' {

            BeforeEach {
                Set-Variable -Name 'IsLinux' -Value $true -Force -Scope Script

                $InvokeLumos = Invoke-Lumos -Dark -DarkWallpaper '/home/mark/wallpaper.png'
            }

            It 'Should set only the dark picture-uri key via gsettings' {
                Should -Invoke Invoke-GSettings -Times 1 -Exactly -ParameterFilter {
                    ($Arguments -join ' ') -eq 'set org.gnome.desktop.background picture-uri-dark file:///home/mark/wallpaper.png'
                }
                Should -Invoke Invoke-GSettings -Times 0 -Exactly -ParameterFilter {
                    ($Arguments -join ' ') -eq 'set org.gnome.desktop.background picture-uri file:///home/mark/wallpaper.png'
                }
            }

            It 'Should not call the Windows-only Set-Wallpaper function' {
                Should -Invoke Set-Wallpaper -Times 0 -Exactly
            }
        }

        Context 'Invoke-Lumos -Light -LightWallpaper on Linux' {

            BeforeEach {
                Set-Variable -Name 'IsLinux' -Value $true -Force -Scope Script

                $InvokeLumos = Invoke-Lumos -Light -LightWallpaper '/home/mark/wallpaper.png'
            }

            It 'Should set only the light picture-uri key via gsettings' {
                Should -Invoke Invoke-GSettings -Times 1 -Exactly -ParameterFilter {
                    ($Arguments -join ' ') -eq 'set org.gnome.desktop.background picture-uri file:///home/mark/wallpaper.png'
                }
                Should -Invoke Invoke-GSettings -Times 0 -Exactly -ParameterFilter {
                    ($Arguments -join ' ') -eq 'set org.gnome.desktop.background picture-uri-dark file:///home/mark/wallpaper.png'
                }
            }

            It 'Should not call the Windows-only Set-Wallpaper function' {
                Should -Invoke Set-Wallpaper -Times 0 -Exactly
            }
        }

        Context 'Invoke-Lumos -Dark -ExcludeSystem -ExcludeApps -IncludeOfficeProPlus on Linux' {

            BeforeEach {
                Set-Variable -Name 'IsLinux' -Value $true -Force -Scope Script

                $InvokeLumos = Invoke-Lumos -Dark -ExcludeSystem -ExcludeApps -IncludeOfficeProPlus
            }

            It 'Should warn that each Windows-only switch is unsupported on Linux' {
                Should -Invoke Write-Error -Times 3 -Exactly
            }
        }

        Context 'Invoke-Lumos on Linux when gsettings is not available' {

            BeforeEach {
                Set-Variable -Name 'IsLinux' -Value $true -Force -Scope Script

                Mock Get-Command { $null } -ParameterFilter { $Name -eq 'gsettings' }
            }

            It 'Should throw, since only GNOME (via gsettings) is currently supported on Linux' {
                { Invoke-Lumos -Dark } | Should -Throw 'Lumos only currently supports Linux via GNOME (using gsettings) or KDE Plasma, neither of which was found on this system.'
            }

            It 'Should not call gsettings' {
                { Invoke-Lumos -Dark } | Should -Throw
                Should -Invoke Invoke-GSettings -Times 0 -Exactly
            }
        }

        Context 'Invoke-Lumos -Sunrise -Sunset' {

            BeforeEach {
                Mock Get-LocalDaylight {}
            }

            It 'Should set <Expected> at <Time> for a schedule of <Sunrise> to <Sunset>, without any lookup' -ForEach @(
                @{ Time = '06:59:59'; Sunrise = '07:00'; Sunset = '19:00'; Expected = 'Dark' }
                @{ Time = '07:00:00'; Sunrise = '07:00'; Sunset = '19:00'; Expected = 'Light' }
                @{ Time = '18:59:59'; Sunrise = '07:00'; Sunset = '19:00'; Expected = 'Light' }
                @{ Time = '19:00:00'; Sunrise = '07:00'; Sunset = '19:00'; Expected = 'Dark' }
                @{ Time = '00:15:00'; Sunrise = '07:00'; Sunset = '00:30'; Expected = 'Light' }
                @{ Time = '00:30:00'; Sunrise = '07:00'; Sunset = '00:30'; Expected = 'Dark' }
                @{ Time = '23:00:00'; Sunrise = '07:00'; Sunset = '00:30'; Expected = 'Light' }
            ) {
                $Script:MockNow = [datetime]$Time
                $Script:ExpectedValue = if ($Expected -eq 'Light') { 1 } else { 0 }
                Mock Get-Date { $Script:MockNow }

                Invoke-Lumos -Auto -Sunrise $Sunrise -Sunset $Sunset

                Should -Invoke Get-UserLocation -Times 0 -Exactly
                Should -Invoke Get-LocalDaylight -Times 0 -Exactly
                Should -Invoke Set-ItemProperty -Times 1 -Exactly -ParameterFilter {
                    $Name -eq 'SystemUsesLightTheme' -and $Value -eq $Script:ExpectedValue
                }
            }

            It 'Should imply -Auto rather than toggling' {
                Mock Get-Date { [datetime]'12:00' }
                Mock Get-ItemProperty { [pscustomobject]@{ SystemUsesLightTheme = 1; AppsUseLightTheme = 1 } } -ParameterFilter { $Name -eq 'SystemUsesLightTheme' -or $Name -eq 'AppsUseLightTheme' }

                Invoke-Lumos -Sunrise '07:00' -Sunset '19:00'

                Should -Invoke Set-ItemProperty -Times 0 -Exactly
            }

            It 'Should throw if only one of them is specified' {
                { Invoke-Lumos -Auto -Sunrise '07:00' } | Should -Throw '-Sunrise and -Sunset must both be specified together.'
                { Invoke-Lumos -Auto -Sunset '19:00' } | Should -Throw '-Sunrise and -Sunset must both be specified together.'
            }
        }

        Context 'Invoke-Lumos -Auto where the sun does not rise or set today' {

            It 'Should set the theme to <Value> during polar <Polar>' -ForEach @(
                @{ Polar = 'Day'; Value = 1 }
                @{ Polar = 'Night'; Value = 0 }
            ) {
                $Script:MockPolar = $Polar
                $Script:ExpectedValue = $Value
                Mock Get-LocalDaylight { [pscustomobject]@{ Sunrise = $null; Sunset = $null; Polar = $Script:MockPolar } }

                Invoke-Lumos -Auto

                Should -Invoke Set-ItemProperty -Times 1 -Exactly -ParameterFilter {
                    $Name -eq 'SystemUsesLightTheme' -and $Value -eq $Script:ExpectedValue
                }
            }
        }

        Context 'Invoke-Lumos toggling with wallpapers' {

            It 'Should use the <Expected> wallpaper on Windows when the current theme value is <Current>' -ForEach @(
                @{ Current = 1; Expected = 'dark.png' }
                @{ Current = 0; Expected = 'light.png' }
            ) {
                $Script:MockTheme = $Current
                $Script:ExpectedImage = $Expected
                Mock Get-ItemProperty { [pscustomobject]@{ SystemUsesLightTheme = $Script:MockTheme; AppsUseLightTheme = $Script:MockTheme } } -ParameterFilter { $Name -eq 'SystemUsesLightTheme' -or $Name -eq 'AppsUseLightTheme' }

                Invoke-Lumos -DarkWallpaper 'dark.png' -LightWallpaper 'light.png'

                Should -Invoke Set-Wallpaper -Times 1 -Exactly -ParameterFilter { $Image -eq $Script:ExpectedImage }
            }

            It 'Should use the <Expected> wallpaper on MacOS when toggling with dark mode <DarkMode>' -ForEach @(
                @{ DarkMode = 'true'; Expected = 'light.png' }
                @{ DarkMode = 'false'; Expected = 'dark.png' }
            ) {
                Set-Variable -Name 'IsMacOS' -Value $true -Force -Scope Script
                Set-Variable -Name 'PSVersionTable' -Value @{ PSVersion = [Version]'7.4' } -Force -Scope Script
                $Script:MockDarkMode = $DarkMode
                $Script:ExpectedImage = $Expected
                Mock Invoke-AppleScript { $Script:MockDarkMode } -ParameterFilter { $Command -like '*get dark mode' }

                try {
                    Invoke-Lumos -DarkWallpaper 'dark.png' -LightWallpaper 'light.png'
                }
                finally {
                    Remove-Variable -Name 'PSVersionTable' -Force -Scope Script
                }

                Should -Invoke Invoke-AppleScript -Times 1 -Exactly -ParameterFilter { $Command -like "*set picture to `"$Script:ExpectedImage`"" }
            }

            It 'Should use the light wallpaper on Linux when toggling from dark' {
                Set-Variable -Name 'IsLinux' -Value $true -Force -Scope Script
                Mock Invoke-GSettings { "'prefer-dark'" } -ParameterFilter { $Arguments[0] -eq 'get' }

                Invoke-Lumos -DarkWallpaper '/dark.png' -LightWallpaper '/light.png'

                Should -Invoke Invoke-GSettings -Times 1 -Exactly -ParameterFilter {
                    ($Arguments -join ' ') -eq 'set org.gnome.desktop.background picture-uri file:///light.png'
                }
            }
        }

        Context 'Invoke-Lumos wallpaper handling' {

            It 'Should ignore a $Wallpaper variable belonging to the caller' {
                $Global:Wallpaper = 'c:\not-requested.png'

                try { Invoke-Lumos -Dark } finally { Remove-Variable -Name 'Wallpaper' -Scope Global }

                Should -Invoke Set-Wallpaper -Times 0 -Exactly
            }

            It 'Should warn, but still switch theme, when the wallpaper does not exist' {
                Mock Resolve-WallpaperPath { throw 'Could not find the wallpaper file.' }

                Invoke-Lumos -Dark -DarkWallpaper 'missing.png' -WarningVariable Warnings -WarningAction SilentlyContinue

                Should -Invoke Set-ItemProperty -Times 2 -Exactly
                Should -Invoke Set-Wallpaper -Times 0 -Exactly
                "$Warnings" | Should -BeLike '*Could not find the wallpaper file*'
            }
        }

        Context 'Invoke-Lumos toggling repeatedly with -ExcludeSystem' {

            It 'Should keep alternating the Apps theme' {
                $Script:MockApps = 1
                Mock Get-ItemProperty { [pscustomobject]@{ SystemUsesLightTheme = 1; AppsUseLightTheme = $Script:MockApps } } -ParameterFilter { $Name -eq 'SystemUsesLightTheme' -or $Name -eq 'AppsUseLightTheme' }
                Mock Set-ItemProperty { $Script:MockApps = $Value }

                $Result = 1..3 | ForEach-Object { Invoke-Lumos -ExcludeSystem; $Script:MockApps }

                $Result | Should -Be 0, 1, 0
            }
        }

        Context 'Invoke-Lumos broadcast order' {

            It 'Should only <Command> after both theme values have been written' -ForEach @(
                @{ Command = 'broadcast'; Restart = $false }
                @{ Command = 'restart'; Restart = $true }
            ) {
                $Script:Calls = @()
                Mock Set-ItemProperty { $Script:Calls += $Name }
                Mock Send-SettingChangeMessage { $Script:Calls += 'broadcast' }
                Mock Stop-Process { $Script:Calls += 'restart' }

                Invoke-Lumos -Dark -RestartExplorer:$Restart

                $Script:Calls | Should -Be 'SystemUsesLightTheme', 'AppsUseLightTheme', $Command
            }
        }

        Context 'Invoke-Lumos -IncludeOfficeProPlus with several Office identities' -Skip:(-not ($PSVersionTable.PSEdition -eq 'Desktop' -or $IsWindows)) {

            It 'Should update every identity, set the wallpaper, and not break out of the calling loop' {
                Mock Test-Path { $true }
                Mock Get-ChildItem { [pscustomobject]@{ Name = 'HKEY_CURRENT_USER\one' }, [pscustomobject]@{ Name = 'HKEY_CURRENT_USER\two' } }
                Mock Get-ItemProperty { [pscustomobject]@{ Data = [byte[]](0, 0, 0, 0) } } -ParameterFilter { $Name -eq 'Data' }

                $Completed = 0
                foreach ($i in 1, 2) {
                    Invoke-Lumos -Dark -IncludeOfficeProPlus -DarkWallpaper 'dark.png'
                    $Completed++
                }

                $Completed | Should -Be 2
                Should -Invoke Set-ItemProperty -Times 4 -Exactly -ParameterFilter { $Name -eq 'Data' }
                Should -Invoke Set-Wallpaper -Times 2 -Exactly
            }
        }

        Context 'Invoke-Lumos with an unreadable defaults file' {

            It 'Should warn once and still switch theme' {
                Mock Get-LumosDefault { Write-Warning 'Ignoring the saved defaults' }

                Invoke-Lumos -Dark -WarningVariable Warnings -WarningAction SilentlyContinue

                @($Warnings).Count | Should -Be 1
                Should -Invoke Set-ItemProperty -Times 2 -Exactly
            }
        }

        Context 'Invoke-Lumos on Linux with KDE' {

            BeforeEach {
                Set-Variable -Name 'IsLinux' -Value $true -Force -Scope Script
                $env:XDG_CURRENT_DESKTOP = 'KDE'
            }

            AfterEach {
                $env:XDG_CURRENT_DESKTOP = 'GNOME'
            }

            It 'Should apply the <Scheme> color scheme and wallpaper for <Mode>' -ForEach @(
                @{ Mode = 'Dark'; Scheme = 'BreezeDark'; Image = '/dark.png' }
                @{ Mode = 'Light'; Scheme = 'BreezeLight'; Image = '/light.png' }
            ) {
                Invoke-Lumos $Mode -DarkWallpaper '/dark.png' -LightWallpaper '/light.png'

                $Script:Expected = $Scheme, $Image
                Should -Invoke Invoke-PlasmaCommand -Times 1 -Exactly -ParameterFilter { $Name -eq 'plasma-apply-colorscheme' -and $Argument -eq $Script:Expected[0] }
                Should -Invoke Invoke-PlasmaCommand -Times 1 -Exactly -ParameterFilter { $Name -eq 'plasma-apply-wallpaperimage' -and $Argument -eq $Script:Expected[1] }
                Should -Invoke Invoke-GSettings -Times 0 -Exactly
            }

            It 'Should toggle from the current theme' {
                Mock Get-KdeTheme { 'Dark' }

                Invoke-Lumos

                Should -Invoke Invoke-PlasmaCommand -Times 1 -Exactly -ParameterFilter { $Argument -eq 'BreezeLight' }
            }
        }

        Context 'Invoke-Lumos -WhatIf' {

            It 'Should not change anything on <Platform>' -ForEach @(
                @{ Platform = 'Windows' }
                @{ Platform = 'MacOS' }
                @{ Platform = 'Linux' }
            ) {
                if ($Platform -ne 'Windows') { Set-Variable -Name "Is$Platform" -Value $true -Force -Scope Script }
                $Script:HookRan = $false

                # A toggle has to read the current theme, which is all that should happen
                Invoke-Lumos -DarkWallpaper 'dark.png' -LightWallpaper 'light.png' -RestartExplorer -IncludeOfficeProPlus -OnSwitch { $Script:HookRan = $true } -PassThru -WhatIf |
                    Should -BeNullOrEmpty

                Should -Invoke Set-ItemProperty -Times 0 -Exactly
                Should -Invoke Send-SettingChangeMessage -Times 0 -Exactly
                Should -Invoke Stop-Process -Times 0 -Exactly
                Should -Invoke Set-Wallpaper -Times 0 -Exactly
                Should -Invoke Invoke-AppleScript -Times 0 -Exactly -ParameterFilter { $Command -notlike '*get dark mode' }
                Should -Invoke Invoke-GSettings -Times 0 -Exactly -ParameterFilter { $Arguments[0] -ne 'get' }
                $Script:HookRan | Should -Be $false
            }
        }

        Context 'Invoke-Lumos -PassThru' {

            It 'Should return the theme and that it changed on Windows' {
                $Result = Invoke-Lumos -Dark -DarkWallpaper 'dark.png' -PassThru

                $Result.Theme | Should -Be 'Dark'
                $Result.Changed | Should -Be $true
                $Result.Wallpaper | Should -Be 'dark.png'
            }

            It 'Should return that nothing changed when the theme was already active on <Platform>' -ForEach @(
                @{ Platform = 'Windows' }
                @{ Platform = 'MacOS' }
                @{ Platform = 'Linux' }
            ) {
                if ($Platform -ne 'Windows') { Set-Variable -Name "Is$Platform" -Value $true -Force -Scope Script }
                Mock Get-ItemProperty { [pscustomobject]@{ SystemUsesLightTheme = 0; AppsUseLightTheme = 0 } } -ParameterFilter {
                    $Name -eq 'SystemUsesLightTheme' -or $Name -eq 'AppsUseLightTheme'
                }
                Mock Get-LumosTheme { 'Dark' }

                (Invoke-Lumos -Dark -PassThru).Changed | Should -Be $false
            }
        }

        Context 'Invoke-Lumos -OnSwitch' {

            It 'Should run the script block after the theme is set, with the <Mode> theme as its argument' -ForEach @(
                @{ Mode = 'Dark' }
                @{ Mode = 'Light' }
            ) {
                $Script:Events = @()
                Mock Send-SettingChangeMessage { $Script:Events += 'broadcast' }

                Invoke-Lumos $Mode -OnSwitch { param($Theme) $Script:Events += $Theme; 'output' } | Should -BeNullOrEmpty

                $Script:Events | Should -Be 'broadcast', $Mode
            }

            It 'Should report an error in the script block, but still return the result' {
                (Invoke-Lumos -Dark -OnSwitch { throw 'broken' } -PassThru).Theme | Should -Be 'Dark'

                Should -Invoke Write-Error -Times 1 -Exactly -ParameterFilter { $Message -like '*script block failed: broken*' }
            }

            It 'Should run the saved script block, unless another is specified' {
                $Global:LumosTestHook = @()
                Mock Get-LumosDefaultValue { if ($Name -eq 'OnSwitch') { 'param($Theme) $Global:LumosTestHook += $Theme' } else { $Value } }

                try {
                    Invoke-Lumos -Dark
                    Invoke-Lumos -Light -OnSwitch {}
                    $Global:LumosTestHook | Should -Be @('Dark')
                }
                finally {
                    Remove-Variable -Name 'LumosTestHook' -Scope Global
                }
            }

            It 'Should warn, but still switch theme, when the saved script block is not valid' {
                Mock Get-LumosDefaultValue { if ($Name -eq 'OnSwitch') { 'if (' } else { $Value } }

                Invoke-Lumos -Dark -WarningVariable Warnings -WarningAction SilentlyContinue

                "$Warnings" | Should -BeLike 'Ignoring the saved -OnSwitch*'
                Should -Invoke Set-ItemProperty -Times 2 -Exactly
            }
        }

        Context 'Invoke-Lumos -SunriseOffset/-SunsetOffset' {

            BeforeEach {
                Mock Get-LocalDaylight { [pscustomobject]@{ Sunrise = [datetime]'07:00'; Sunset = [datetime]'19:00'; Polar = $null } }
            }

            It 'Should pick <Expected> at <Time> with offsets of <Sunrise> and <Sunset>' -ForEach @(
                @{ Time = '18:45'; Sunrise = 0; Sunset = -30; Expected = 'Dark' }
                @{ Time = '18:15'; Sunrise = 0; Sunset = -30; Expected = 'Light' }
                @{ Time = '19:15'; Sunrise = 0; Sunset = 30; Expected = 'Light' }
                @{ Time = '07:15'; Sunrise = 30; Sunset = 0; Expected = 'Dark' }
                @{ Time = '06:45'; Sunrise = -30; Sunset = 0; Expected = 'Light' }
            ) {
                $Script:MockNow = [datetime]$Time
                Mock Get-Date { $Script:MockNow }

                # Specifying an offset is enough to imply -Auto
                (Invoke-Lumos -SunriseOffset $Sunrise -SunsetOffset $Sunset -PassThru).Theme | Should -Be $Expected
            }

            It 'Should use saved offsets, but not with explicit times' {
                Mock Get-LumosDefaultValue { if ($Name -eq 'SunsetOffset') { -30 } else { $Value } }
                Mock Get-Date { [datetime]'18:45' }

                (Invoke-Lumos -Auto -PassThru).Theme | Should -Be 'Dark'
                (Invoke-Lumos -Auto -Sunrise '07:00' -Sunset '19:00' -PassThru).Theme | Should -Be 'Light'
            }

            It 'Should throw when combined with explicit times' {
                { Invoke-Lumos -Sunrise '07:00' -Sunset '19:00' -SunsetOffset -30 } | Should -Throw '*cannot be combined*'
            }
        }
    }
}