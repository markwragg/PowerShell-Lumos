if (-not $PSScriptRoot) { $PSScriptRoot = Split-Path $MyInvocation.MyCommand.Path -Parent }

$PSVersion = $PSVersionTable.PSVersion.Major
$Root = "$PSScriptRoot\..\"
$Module = 'Lumos'

if (Get-Module -Name $Module) {
    Remove-Module -Name $Module -Force
}
Import-Module "$Root\$Module" -Force

# Depends on the Windows-only ScheduledTasks module, so these tests only run on Windows.
$IsWindowsPlatform = $PSVersionTable.PSEdition -eq 'Desktop' -or $IsWindows

Describe "Update-LumosScheduledTask PS$PSVersion" -Skip:(-not $IsWindowsPlatform) {

    InModuleScope Lumos {

        BeforeEach {

            # Actions/Principal/Settings are left as real CIM objects (built via the real New-ScheduledTask*
            # cmdlets) rather than plain stand-ins, since Update-LumosScheduledTask passes them straight into
            # New-ScheduledTask's CimInstance-typed parameters, which reject plain PSCustomObjects.
            Mock Get-ScheduledTask {
                [pscustomobject]@{
                    TaskName  = 'Lumos'
                    Actions   = New-ScheduledTaskAction -Execute 'pwsh.exe' -Argument "-Command Invoke-Lumos -Auto -Sunrise '01:00:00' -Sunset '02:00:00' -ExcludeApps"
                    Principal = New-ScheduledTaskPrincipal -UserId $env:USERNAME -LogonType Interactive
                    Settings  = New-ScheduledTaskSettingsSet -StartWhenAvailable
                }
            }

            Mock Unregister-ScheduledTask {}
            Mock Register-ScheduledTask {}
            Mock Get-LumosDefaultValue { $Value }

            $Script:MockSunrise = Get-Date -Hour 7 -Minute 0 -Second 0 -Millisecond 0
            $Script:MockSunset = Get-Date -Hour 19 -Minute 0 -Second 0 -Millisecond 0

            Mock Get-UserLocation {
                [pscustomobject]@{
                    Latitude  = 51.5074
                    Longitude = -0.1278
                }
            }

            Mock Get-LocalDaylight {
                [pscustomobject]@{
                    Sunrise = $Script:MockSunrise
                    Sunset  = $Script:MockSunset
                }
            }
        }

        Context 'Update-LumosScheduledTask' {

            BeforeEach {
                $UpdateLumosScheduledTask = Update-LumosScheduledTask -Confirm:$false
            }

            It 'Should return null' {
                $UpdateLumosScheduledTask | Should -Be $null
            }

            It 'Should check that the Lumos scheduled task exists' {
                Should -Invoke Get-ScheduledTask -Times 1 -Exactly -ParameterFilter {
                    $TaskName -eq 'Lumos'
                }
            }

            It 'Should look up the current location and daylight times' {
                Should -Invoke Get-UserLocation -Times 1 -Exactly

                Should -Invoke Get-LocalDaylight -Times 1 -Exactly -ParameterFilter {
                    $Latitude -eq 51.5074 -and $Longitude -eq -0.1278
                }
            }

            It 'Should replace the Lumos scheduled task, without unregistering it first' {
                Should -Invoke Unregister-ScheduledTask -Times 0 -Exactly

                Should -Invoke Register-ScheduledTask -Times 1 -Exactly -ParameterFilter {
                    $TaskName -eq 'Lumos' -and
                    $Force -and
                    $InputObject.Triggers.Count -eq 2 -and
                    ([datetime]$InputObject.Triggers[0].StartBoundary) -eq $Script:MockSunrise -and
                    ([datetime]$InputObject.Triggers[1].StartBoundary) -eq $Script:MockSunset
                }
            }

            It 'Should only change the times in the existing action, and preserve the principal' {
                Should -Invoke Register-ScheduledTask -Times 1 -Exactly -ParameterFilter {
                    $InputObject.Actions[0].Execute -eq 'pwsh.exe' -and
                    $InputObject.Actions[0].Arguments -eq "-Command Invoke-Lumos -Auto -Sunrise '07:00:00' -Sunset '19:00:00' -ExcludeApps" -and
                    $InputObject.Principal.UserId -eq $env:USERNAME
                }
            }
        }

        Context 'Update-LumosScheduledTask with -WhatIf' {

            BeforeEach {
                Update-LumosScheduledTask -WhatIf
            }

            It 'Should not recreate the scheduled task' {
                Should -Invoke Unregister-ScheduledTask -Times 0 -Exactly
                Should -Invoke Register-ScheduledTask -Times 0 -Exactly
            }
        }

        Context 'Update-LumosScheduledTask when no Lumos scheduled task exists' {

            BeforeEach {
                Mock Get-ScheduledTask {}
                Mock Write-Warning {}

                $UpdateLumosScheduledTask = Update-LumosScheduledTask -Confirm:$false
            }

            It 'Should return null without updating anything' {
                $UpdateLumosScheduledTask | Should -Be $null

                Should -Invoke Register-ScheduledTask -Times 0 -Exactly
            }

            It 'Should warn that no Lumos scheduled task was found' {
                Should -Invoke Write-Warning -Times 1 -Exactly -ParameterFilter {
                    $Message -eq "No 'Lumos' scheduled task was found. Run Register-LumosScheduledTask first."
                }
            }
        }

        Context 'Update-LumosScheduledTask when the current location cannot be determined' {

            BeforeEach {
                Mock Get-UserLocation {}
                Mock Write-Error {}

                $UpdateLumosScheduledTask = Update-LumosScheduledTask -Confirm:$false
            }

            It 'Should return null without updating anything' {
                $UpdateLumosScheduledTask | Should -Be $null

                Should -Invoke Register-ScheduledTask -Times 0 -Exactly
            }

            It 'Should write an error that the current location could not be determined' {
                Should -Invoke Write-Error -Times 1 -Exactly -ParameterFilter {
                    $Message -eq 'Could not get sunrise/sunset data for the current user.'
                }
            }
        }

        Context 'Update-LumosScheduledTask with offsets' {

            It 'Should move the calculated times, and keep the description' {
                Mock Get-ScheduledTask {
                    [pscustomobject]@{
                        Description = 'Schedule source: Location.'
                        Actions     = New-ScheduledTaskAction -Execute 'pwsh.exe' -Argument "-Command Invoke-Lumos -Auto -Sunrise '01:00:00' -Sunset '02:00:00'"
                        Principal   = New-ScheduledTaskPrincipal -UserId $env:USERNAME -LogonType Interactive
                        Settings    = New-ScheduledTaskSettingsSet
                    }
                }

                Update-LumosScheduledTask -SunriseOffset 15 -SunsetOffset -30 -Confirm:$false

                Should -Invoke Register-ScheduledTask -Times 1 -Exactly -ParameterFilter {
                    $InputObject.Description -eq 'Schedule source: Location.' -and
                    $InputObject.Triggers[1].StartBoundary -like '*T18:30:00' -and
                    $InputObject.Actions[0].Arguments -like "*-Sunrise '07:15:00' -Sunset '18:30:00'"
                }
            }
        }

        Context 'Update-LumosScheduledTask when the new times cannot be determined' {

            It 'Should leave the existing task alone when <Reason>' -ForEach @(
                @{ Reason = 'the lookup returns nothing'; Daylight = $null }
                @{ Reason = 'the sun does not rise or set'; Daylight = [pscustomobject]@{ Sunrise = $null; Sunset = $null; Polar = 'Day' } }
            ) {
                $Script:MockDaylight = $Daylight
                Mock Get-LocalDaylight { $Script:MockDaylight }

                Update-LumosScheduledTask -Confirm:$false -WarningAction SilentlyContinue

                Should -Invoke Unregister-ScheduledTask -Times 0 -Exactly
                Should -Invoke Register-ScheduledTask -Times 0 -Exactly
            }
        }

        Context 'Update-LumosScheduledTask -FromNightLight' {

            It 'Should use the Night Light times without looking up the location' {
                Mock Get-NightLightSchedule { [pscustomobject]@{ Sunrise = [datetime]'06:30'; Sunset = [datetime]'21:15' } }

                Update-LumosScheduledTask -FromNightLight -Confirm:$false

                Should -Invoke Get-UserLocation -Times 0 -Exactly
                Should -Invoke Register-ScheduledTask -Times 1 -Exactly -ParameterFilter {
                    $InputObject.Actions[0].Arguments -like "*-Sunrise '06:30:00' -Sunset '21:15:00'*" -and
                    $InputObject.Triggers[0].StartBoundary -like '*T06:30:00'
                }
            }
        }

        Context 'Update-LumosScheduledTask with a task registered by an older version' {

            It 'Should warn that it needs to be registered again' {
                Mock Get-ScheduledTask {
                    [pscustomobject]@{
                        Actions   = New-ScheduledTaskAction -Execute 'pwsh.exe' -Argument '-Command Invoke-Lumos -Auto'
                        Principal = New-ScheduledTaskPrincipal -UserId $env:USERNAME -LogonType Interactive
                        Settings  = New-ScheduledTaskSettingsSet
                    }
                }

                Update-LumosScheduledTask -Confirm:$false -WarningVariable Warnings -WarningAction SilentlyContinue

                "$Warnings" | Should -BeLike '*Re-run Register-LumosScheduledTask*'
            }
        }
    }
}
