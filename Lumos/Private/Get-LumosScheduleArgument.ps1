Function Get-LumosScheduleArgument {
    <#
        .SYNOPSIS
            Returns the Invoke-Lumos arguments that give a scheduled task the same times as its triggers.

        .EXAMPLE
            Get-LumosScheduleArgument -Sunrise '07:00' -Sunset '19:00'

            Returns: -Sunrise '07:00:00' -Sunset '19:00:00'
    #>
    [CmdletBinding()]
    Param(
        [Parameter(Mandatory)]
        [datetime]
        $Sunrise,

        [Parameter(Mandatory)]
        [datetime]
        $Sunset
    )

    # The invariant culture matters: some cultures replace ':' with a character that wouldn't parse back.
    $Culture = [cultureinfo]::InvariantCulture

    "-Sunrise '$($Sunrise.ToString('HH:mm:ss', $Culture))' -Sunset '$($Sunset.ToString('HH:mm:ss', $Culture))'"
}
