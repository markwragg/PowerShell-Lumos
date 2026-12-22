Function Get-LocalDaylight {
    <#
        .SYNOPSIS
            Returns the sunrise and sunset times for the specified location, in local time.

        .DESCRIPTION
            Calculates sunrise/sunset offline using the standard sunrise equation, which is accurate to within
            a minute or two at most latitudes - so no network access is needed, and the times always belong to
            the same solar day whatever the time zone.

            Inside the polar circles the sun may not rise or set at all on a given day. In that case Sunrise
            and Sunset are $null, and Polar is 'Day' (the sun is always up) or 'Night' (it is always down).

        .EXAMPLE
            Get-LocalDaylight -Latitude 51.5074 -Longitude -0.1278

            Result
            -----------
            Sunrise : 06/08/2019 05:32:57
            Sunset  : 06/08/2019 20:39:17
            Polar   :
    #>
    [cmdletbinding()]
    Param(
        [Parameter(Mandatory)]
        [double]
        $Latitude,

        [Parameter(Mandatory)]
        [double]
        $Longitude,

        [datetime]
        $Date = [datetime]::Today
    )

    $Radians = [Math]::PI / 180
    $Epoch = [datetime]::new(2000, 1, 1, 12, 0, 0, [DateTimeKind]::Utc)

    # Mean solar noon at this longitude, in days since the J2000 epoch
    $MeanNoon = ($Date.Date - [datetime]::new(2000, 1, 1)).Days - ($Longitude / 360)

    $Anomaly = (357.5291 + 0.98560028 * $MeanNoon) % 360 * $Radians
    $Center = 1.9148 * [Math]::Sin($Anomaly) + 0.02 * [Math]::Sin(2 * $Anomaly) + 0.0003 * [Math]::Sin(3 * $Anomaly)
    $EclipticLongitude = (($Anomaly / $Radians + $Center + 180 + 102.9372) % 360) * $Radians
    $SolarNoon = $MeanNoon + 0.0053 * [Math]::Sin($Anomaly) - 0.0069 * [Math]::Sin(2 * $EclipticLongitude)

    $SinDeclination = [Math]::Sin($EclipticLongitude) * [Math]::Sin(23.4397 * $Radians)
    $CosDeclination = [Math]::Sqrt(1 - $SinDeclination * $SinDeclination)

    # -0.833 degrees allows for atmospheric refraction and the radius of the sun's disc
    $CosHourAngle = ([Math]::Sin(-0.833 * $Radians) - [Math]::Sin($Latitude * $Radians) * $SinDeclination) /
    ([Math]::Cos($Latitude * $Radians) * $CosDeclination)

    if ([Math]::Abs($CosHourAngle) -gt 1) {
        return [pscustomobject]@{
            Sunrise = $null
            Sunset  = $null
            Polar   = if ($CosHourAngle -lt 0) { 'Day' } else { 'Night' }
        }
    }

    $HalfDay = [Math]::Acos($CosHourAngle) / $Radians / 360

    [pscustomobject]@{
        Sunrise = $Epoch.AddDays($SolarNoon - $HalfDay).ToLocalTime()
        Sunset  = $Epoch.AddDays($SolarNoon + $HalfDay).ToLocalTime()
        Polar   = $null
    }
}
