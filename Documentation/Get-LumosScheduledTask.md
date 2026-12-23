# Get-LumosScheduledTask

## SYNOPSIS
Gets the scheduled tasks created by Register-LumosScheduledTask.

## SYNTAX

```
Get-LumosScheduledTask [-ProgressAction <ActionPreference>] [<CommonParameters>]
```

## DESCRIPTION
Returns the "Lumos" task that switches the theme, and the "Lumos-Maintenance" task that keeps its
times current (if the schedule needs one), with where the times came from and a summary of when each
one runs.
Returns nothing if Lumos hasn't been scheduled.

On Windows these are the full Task Scheduler tasks, so they can be piped to cmdlets such as
Disable-ScheduledTask or Get-ScheduledTaskInfo.
On macOS and Linux, Path is the launchd or systemd
file that defines each one.

## EXAMPLES

### EXAMPLE 1
```
Get-LumosScheduledTask
```

Returns the Lumos scheduled tasks, if there are any.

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
