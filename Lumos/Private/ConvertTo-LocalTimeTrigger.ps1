Function ConvertTo-LocalTimeTrigger {
    <#
        .SYNOPSIS
            Makes a scheduled task trigger fire at a fixed local time all year round.

        .DESCRIPTION
            New-ScheduledTaskTrigger stores its start time in UTC, which Task Scheduler treats as "synchronize
            across time zones" - so a 07:00 trigger moves to 06:00 or 08:00 when the clocks change. A start
            time with no UTC marker follows the local clock instead.

        .EXAMPLE
            New-ScheduledTaskTrigger -Daily -At '07:00' | ConvertTo-LocalTimeTrigger
    #>
    [CmdletBinding()]
    Param(
        [Parameter(Mandatory, ValueFromPipeline)]
        $Trigger
    )
    Process {
        $Trigger.StartBoundary = ([datetime]$Trigger.StartBoundary).ToString('yyyy-MM-ddTHH:mm:ss', [cultureinfo]::InvariantCulture)
        $Trigger
    }
}
