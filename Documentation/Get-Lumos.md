# Get-Lumos

## SYNOPSIS
Gets the current theme, and when Lumos will next switch it.

## SYNTAX

```
Get-Lumos [-ProgressAction <ActionPreference>] [<CommonParameters>]
```

## DESCRIPTION
Returns the current theme, the sunrise and sunset times in use, and the location they are for.
If
Lumos has been scheduled with Register-LumosScheduledTask, it also returns when the theme will next
change and what to.

Without a schedule the times are calculated for your location, including any offsets saved with
Set-LumosDefault, and there is no next switch.
If you haven't saved your location, it is looked up
from your public IP address.

## EXAMPLES

### EXAMPLE 1
```
Get-Lumos
```

Theme          : Light
AppsTheme      : Light
Scheduled      : True
ScheduleSource : Location
NextSwitch     : 23/12/2026 15:58:45
NextTheme      : Dark
Sunrise        : 23/12/2026 08:06:48
Sunset         : 23/12/2026 15:58:45
Latitude       : 51.5074
Longitude      : -0.1278
LocationSource : Saved

## PARAMETERS

### -ProgressAction
{{Fill ProgressAction Description}}

```yaml
Type: ActionPreference
Parameter Sets: (All)
Aliases: proga

Required: False
Position: Named
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### CommonParameters
This cmdlet supports the common parameters: -Debug, -ErrorAction, -ErrorVariable, -InformationAction, -InformationVariable, -OutVariable, -OutBuffer, -PipelineVariable, -Verbose, -WarningAction, and -WarningVariable.
For more information, see about_CommonParameters (http://go.microsoft.com/fwlink/?LinkID=113216).

## INPUTS

## OUTPUTS

## NOTES

## RELATED LINKS
