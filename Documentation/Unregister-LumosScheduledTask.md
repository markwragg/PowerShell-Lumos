# Unregister-LumosScheduledTask

## SYNOPSIS
Removes the scheduled tasks created by Register-LumosScheduledTask.

## SYNTAX

```
Unregister-LumosScheduledTask [-ProgressAction <ActionPreference>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## DESCRIPTION
Removes both the "Lumos" and "Lumos-Maintenance" tasks, so that the theme is no longer switched
automatically.
The current theme, and any defaults saved with Set-LumosDefault, are left as they are.

## EXAMPLES

### EXAMPLE 1
```
Unregister-LumosScheduledTask
```

Stops Lumos from switching the theme automatically.

### EXAMPLE 2
```
Unregister-LumosScheduledTask -WhatIf
```

Shows which tasks would be removed, without removing them.

## PARAMETERS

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
