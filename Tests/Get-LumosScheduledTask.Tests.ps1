if (-not $PSScriptRoot) { $PSScriptRoot = Split-Path $MyInvocation.MyCommand.Path -Parent }

$PSVersion = $PSVersionTable.PSVersion.Major
$Root = "$PSScriptRoot\..\"
$Module = 'Lumos'

if (Get-Module -Name $Module) {
    Remove-Module -Name $Module -Force
}
Import-Module "$Root\$Module" -Force
# Depends on the Windows-only ScheduledTasks module. LumosSchedule.Tests.ps1 covers the other platforms.
$IsWindowsPlatform = $PSVersionTable.PSEdition -eq 'Desktop' -or $IsWindows

Describe "Get-LumosScheduledTask and Unregister-LumosScheduledTask PS$PSVersion" -Skip:(-not $IsWindowsPlatform) {

    InModuleScope Lumos {

        BeforeEach {
            $Script:Description = 'Schedule source: Night Light.'
            $Script:Argument = "-Command Invoke-Lumos -Auto -Sunrise '07:10:48' -Sunset '19:20:30'"
            $Script:MaintenanceArgument = '-Command Update-LumosScheduledTask'

            Mock Get-ScheduledTask {
                [pscustomobject]@{
                    TaskName    = 'Lumos'
                    Description = $Script:Description
                    Actions     = New-ScheduledTaskAction -Execute 'pwsh.exe' -Argument $Script:Argument
                    Triggers    = @((New-ScheduledTaskTrigger -Daily -At '07:00'), (New-ScheduledTaskTrigger -Daily -At '19:00'))
                    State       = 'Ready'
                }
            } -ParameterFilter { $TaskName -eq 'Lumos' }

            Mock Get-ScheduledTask {
                [pscustomobject]@{
                    TaskName = 'Lumos-Maintenance'
                    Actions  = New-ScheduledTaskAction -Execute 'pwsh.exe' -Argument $Script:MaintenanceArgument
                    Triggers = @(New-ScheduledTaskTrigger -Weekly -DaysOfWeek Wednesday -At '13:15')
                    State    = 'Ready'
                }
            } -ParameterFilter { $TaskName -eq 'Lumos-Maintenance' }

            Mock Unregister-ScheduledTask {}
        }

        It 'Should return both tasks with their schedule' {
            $Tasks = Get-LumosScheduledTask

            $Tasks.TaskName | Should -Be 'Lumos', 'Lumos-Maintenance'
            $Tasks.ScheduleSource | Should -Be 'Night Light', 'Night Light'
            $Tasks.Schedule | Should -Be 'Light 07:10, Dark 19:20', 'Weekly Wednesday 13:15'
            $Tasks[0].Sunset.TimeOfDay | Should -Be ([timespan]'19:20:30')
            $Tasks[0].PSObject.TypeNames[0] | Should -Be 'Lumos.ScheduledTask'
        }

        It 'Should work out that an older task came from <Expected>' -ForEach @(
            @{ MaintenanceArgument = '-Command Update-LumosScheduledTask'; Expected = 'Location' }
            @{ MaintenanceArgument = '-Command Update-LumosScheduledTask -FromNightLight'; Expected = 'Night Light' }
        ) {
            $Script:Description = $null
            $Script:Argument = '-Command Invoke-Lumos -Auto'
            $Script:MaintenanceArgument = $MaintenanceArgument

            $Tasks = Get-LumosScheduledTask

            $Tasks[0].ScheduleSource | Should -Be $Expected
            $Tasks[0].Schedule | Should -Be 'Light 07:00, Dark 19:00'
        }

        It 'Should remove both tasks' {
            Unregister-LumosScheduledTask

            Should -Invoke Unregister-ScheduledTask -Times 1 -Exactly -ParameterFilter { $TaskName -eq 'Lumos' }
            Should -Invoke Unregister-ScheduledTask -Times 1 -Exactly -ParameterFilter { $TaskName -eq 'Lumos-Maintenance' }
        }

        It 'Should not remove anything with -WhatIf' {
            Unregister-LumosScheduledTask -WhatIf

            Should -Invoke Unregister-ScheduledTask -Times 0 -Exactly
        }

        It 'Should return nothing, and warn when unregistering, if there are no tasks' {
            Mock Get-ScheduledTask {} -ParameterFilter { $TaskName -like 'Lumos*' }
            Mock Get-ScheduledTask {} -ParameterFilter { $TaskName -eq 'Lumos' }
            Mock Get-ScheduledTask {} -ParameterFilter { $TaskName -eq 'Lumos-Maintenance' }

            Get-LumosScheduledTask | Should -BeNullOrEmpty

            Unregister-LumosScheduledTask -WarningVariable Warnings -WarningAction SilentlyContinue
            "$Warnings" | Should -Be 'No Lumos scheduled tasks were found.'
        }
    }
}
