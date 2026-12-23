Function Unregister-LumosScheduledTask {
    <#
        .SYNOPSIS
            Removes the scheduled tasks created by Register-LumosScheduledTask.

        .DESCRIPTION
            Removes both the "Lumos" and "Lumos-Maintenance" tasks, so that the theme is no longer switched
            automatically. The current theme, and any defaults saved with Set-LumosDefault, are left as they are.

        .EXAMPLE
            Unregister-LumosScheduledTask

            Stops Lumos from switching the theme automatically.

        .EXAMPLE
            Unregister-LumosScheduledTask -WhatIf

            Shows which tasks would be removed, without removing them.
    #>
    [CmdletBinding(SupportsShouldProcess)]
    Param()

    $Found = $false

    # Maintenance goes first, so that it can't run and find the task it maintains is missing
    foreach ($Name in 'Lumos-Maintenance', 'Lumos') {
        if ($IsMacOS -or $IsLinux) {
            if (-not (Get-ScheduleFilePath -Name $Name | Where-Object { Test-Path -LiteralPath $_ })) { continue }
        }
        elseif (-not (Get-ScheduledTask -TaskName $Name -ErrorAction SilentlyContinue)) { continue }

        $Found = $true

        if ($PSCmdlet.ShouldProcess("$Name scheduled task", 'Remove')) {
            if ($IsMacOS -or $IsLinux) {
                Unregister-ScheduleJob -Name $Name
            }
            else {
                Unregister-ScheduledTask -TaskName $Name -Confirm:$false
            }
        }
    }

    if (-not $Found) {
        Write-Warning 'No Lumos scheduled tasks were found.'
    }
}
