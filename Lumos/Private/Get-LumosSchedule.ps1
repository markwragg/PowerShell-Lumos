Function Get-LumosSchedule {
    <#
        .SYNOPSIS
            Returns the details of the schedule saved by Set-LumosSchedule on macOS or Linux, if there is one.

        .EXAMPLE
            Get-LumosSchedule
    #>
    [CmdletBinding()]
    Param(
        [string]
        $Path = (Get-LumosUserDataPath -FileName 'Lumos.schedule.json')
    )

    # The job's own files are what count, in case they have been removed by hand
    $JobFile = Get-ScheduleFilePath -Name 'Lumos' | Select-Object -Last 1

    if ((Test-Path -LiteralPath $Path) -and (Test-Path -LiteralPath $JobFile)) {
        Get-Content -LiteralPath $Path -Raw | ConvertFrom-Json
    }
}
