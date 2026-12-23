if (-not $PSScriptRoot) { $PSScriptRoot = Split-Path $MyInvocation.MyCommand.Path -Parent }

$PSVersion = $PSVersionTable.PSVersion.Major
$Root = "$PSScriptRoot\..\"
$Module = 'Lumos'

If (Get-Module $Module) {
    Remove-Module $Module -Force
}

Import-Module "$Root\$Module" -Force

Describe "Get-UserLocation PS$PSVersion" {

    InModuleScope Lumos {

        BeforeAll {
            # No saved location, whatever the real defaults on the machine running the tests are
            Mock Get-LumosDefaultValue {}
        }

        Context 'When location is available' {

            BeforeEach {

                Mock Invoke-RestMethod {
                    [pscustomobject]@{
                        ip   = '1.2.3.4'
                        city = 'London'
                        loc  = '51.5074,-0.1278'
                    }
                } -ParameterFilter {
                    $Uri -eq 'https://ipinfo.io/json'
                }

                $GetUserLocation = Get-UserLocation
            }

            It 'Should return the location' {
                $GetUserLocation.Latitude | Should -Be 51.5074
                $GetUserLocation.Longitude | Should -Be -0.1278
                $GetUserLocation.Source | Should -Be 'IP address'
            }

            It 'Should call the ipinfo.io API' {
                Should -Invoke Invoke-RestMethod -Times 1 -Exactly -ParameterFilter {
                    $Uri -eq 'https://ipinfo.io/json'
                }
            }
        }

        Context 'When location data is not returned' {

            BeforeEach {

                Mock Invoke-RestMethod {
                    [pscustomobject]@{
                        ip = '1.2.3.4'
                    }
                }

                $GetUserLocation = Get-UserLocation
            }

            It 'Should return null' {
                $GetUserLocation | Should -Be $null
            }
        }

        Context 'When a location has been saved with Set-LumosDefault' {

            It 'Should return the saved location without calling the ipinfo.io API' {
                Mock Invoke-RestMethod {}
                Mock Get-LumosDefaultValue { if ($Name -eq 'Latitude') { 0 } else { -118.25 } }

                $Result = Get-UserLocation

                $Result.Latitude | Should -Be 0
                $Result.Longitude | Should -Be -118.25
                $Result.Source | Should -Be 'Saved'
                Should -Invoke Invoke-RestMethod -Times 0 -Exactly
            }
        }
    }
}
