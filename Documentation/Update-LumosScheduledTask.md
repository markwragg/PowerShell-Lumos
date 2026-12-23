# Update-LumosScheduledTask

## SYNOPSIS
Updates the "Lumos" scheduled task's sunrise/sunset trigger times to match today.

## SYNTAX

```
Update-LumosScheduledTask [-FromNightLight] [[-SunriseOffset] <Int32>] [[-SunsetOffset] <Int32>]
 [-ProgressAction <ActionPreference>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## DESCRIPTION
Recomputes the current sunrise/sunset for the local user and updates the "Lumos" scheduled task's
two daily triggers to match, so they stay aligned with sunrise/sunset as they drift through the
year.
The times passed to Invoke-Lumos in the task's action are updated to match.
Everything else
about the task is kept as it is.
If the new times can't be determined, the task is left unchanged.

This is intended to be run automatically, once weekly, by the "Lumos-Maintenance" scheduled task
that Register-LumosScheduledTask creates alongside the "Lumos" task itself - not normally called
directly.
It's registered as a separate task, run at a time unlikely to overlap with "Lumos"
actually running, because Windows Task Scheduler won't let a task modify its own definition while
it's the active running instance.

## EXAMPLES

### EXAMPLE 1
```
Update-LumosScheduledTask
```

Updates the "Lumos" scheduled task's triggers to today's sunrise/sunset for the current location.

## PARAMETERS

### -FromNightLight
Use the times Windows' own Night Light feature is currently configured with, instead of calculating
sunrise/sunset for your location (Windows only).

```yaml
Type: SwitchParameter
Parameter Sets: (All)
Aliases:

Required: False
Position: Named
Default value: False
Accept pipeline input: False
Accept wildcard characters: False
```

### -SunriseOffset
The number of minutes to move the calculated sunrise by.
Defaults to the value saved with
Set-LumosDefault -SunriseOffset, if any.
Has no effect with -FromNightLight.

```yaml
Type: Int32
Parameter Sets: (All)
Aliases:

Required: False
Position: 1
Default value: (Get-LumosDefaultValue -Name 'SunriseOffset' -Value 0)
Accept pipeline input: False
Accept wildcard characters: False
```

### -SunsetOffset
The number of minutes to move the calculated sunset by.
Defaults to the value saved with
Set-LumosDefault -SunsetOffset, if any.
Has no effect with -FromNightLight.

```yaml
Type: Int32
Parameter Sets: (All)
Aliases:

Required: False
Position: 2
Default value: (Get-LumosDefaultValue -Name 'SunsetOffset' -Value 0)
Accept pipeline input: False
Accept wildcard characters: False
```

### -WhatIf
Shows what would happen if the cmdlet runs.
The cmdlet is not run.

```yaml
Type: SwitchParameter
Parameter Sets: (All)
Aliases: wi

Required: False
Position: Named
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### -Confirm
Prompts you for confirmation before running the cmdlet.

```yaml
Type: SwitchParameter
Parameter Sets: (All)
Aliases: cf

Required: False
Position: Named
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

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
