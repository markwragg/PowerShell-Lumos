Function Get-NextSwitch {
    <#
        .SYNOPSIS
            Returns when a daily schedule next changes the theme, and which theme it changes to.

        .EXAMPLE
            Get-NextSwitch -Sunrise '07:00' -Sunset '19:00'
    #>
    [CmdletBinding()]
    Param(
        [Parameter(Mandatory)]
        [datetime]
        $Sunrise,

        [Parameter(Mandatory)]
        [datetime]
        $Sunset,

        [datetime]
        $Now = (Get-Date)
    )

    # Only the times of day matter, since the schedule repeats every day
    $Changes = @(
        [pscustomobject]@{ Theme = 'Light'; Time = $Now.Date + $Sunrise.TimeOfDay }
        [pscustomobject]@{ Theme = 'Dark'; Time = $Now.Date + $Sunset.TimeOfDay }
    )

    foreach ($Change in $Changes) {
        if ($Change.Time -le $Now) { $Change.Time = $Change.Time.AddDays(1) }
    }

    $Changes | Sort-Object -Property Time | Select-Object -First 1
}
