Function Add-DaylightOffset {
    <#
        .SYNOPSIS
            Moves calculated sunrise and sunset times earlier or later by a number of minutes.

        .DESCRIPTION
            Throws if the result would leave no daytime or no night, since the two times could then no longer
            be told apart from a schedule that runs past midnight.

        .EXAMPLE
            Get-LocalDaylight -Latitude 51.5 -Longitude -0.1 | Add-DaylightOffset -SunsetOffset -30

            Returns the same sunrise, and a sunset 30 minutes earlier.
    #>
    [CmdletBinding()]
    Param(
        [Parameter(ValueFromPipeline)]
        $DayLight,

        [int]
        $SunriseOffset,

        [int]
        $SunsetOffset
    )
    Process {
        # There is nothing to move if the times couldn't be determined, or the sun doesn't rise or set today
        if (-not $DayLight.Sunrise -or -not $DayLight.Sunset -or -not ($SunriseOffset -or $SunsetOffset)) {
            return $DayLight
        }

        $Sunrise = $DayLight.Sunrise.AddMinutes($SunriseOffset)
        $Sunset = $DayLight.Sunset.AddMinutes($SunsetOffset)

        if ($Sunrise -ge $Sunset -or $Sunset -ge $Sunrise.AddDays(1)) {
            throw "A sunrise offset of $SunriseOffset and sunset offset of $SunsetOffset minutes would leave no time between the two today. Use smaller offsets."
        }

        [pscustomobject]@{
            Sunrise = $Sunrise
            Sunset  = $Sunset
            Polar   = $null
        }
    }
}
