# Register-LumosScheduledTask

## SYNOPSIS
Schedules Lumos to switch the theme automatically at sunrise and sunset.

## SYNTAX

```
Register-LumosScheduledTask [[-Sunrise] <DateTime>] [[-Sunset] <DateTime>] [-FromNightLight]
 [[-SunriseOffset] <Int32>] [[-SunsetOffset] <Int32>] [-ExcludeSystem] [-RestartExplorer] [-ExcludeApps]
 [-IncludeOfficeProPlus] [[-DarkWallpaper] <String>] [[-LightWallpaper] <String>]
 [-ProgressAction <ActionPreference>] [<CommonParameters>]
```

## DESCRIPTION
Use this cmdlet to register a "Lumos" scheduled task that runs Invoke-Lumos (with your
specified parameters) twice daily, at the current sunrise and sunset for your location.

Since sunrise/sunset drift through the year, this also registers a second "Lumos-Maintenance" task
that runs once weekly, at solar noon (the point furthest from both sunrise and sunset) on whichever
day of the week this cmdlet was run, and whose only job is to recompute the current sunrise/sunset
and update the "Lumos" task's trigger times to match via Update-LumosScheduledTask - weekly is
frequent enough to keep the triggers close to sunrise/sunset without needing daily API calls to
determine location and daylight times.

If you'd rather not rely on the automatic sunrise/sunset lookup (or don't want Lumos calling out to
it at all), specify -Sunrise and -Sunset yourself to use fixed daily trigger times instead, or use
-FromNightLight to reuse whichever schedule Windows' own Night Light feature is currently
configured with.
Fixed times don't need to be kept current with the season, so the
"Lumos-Maintenance" task is only registered for -FromNightLight if Night Light is set to "Sunset to
sunrise" - otherwise, re-run this cmdlet if the schedule you're reusing later changes.
If a "Lumos-Maintenance" task was
already registered from a previous run (e.g.
you're switching from the automatic lookup to a fixed
schedule), it's removed, since it would otherwise keep overwriting your fixed times weekly.

On macOS the tasks are launchd agents, and on Linux they are systemd user timers.
They catch up on a
switch that was missed while the computer was asleep or turned off, as the Windows tasks do.
On macOS
that means Lumos also runs when you log in and as soon as you run this cmdlet, at which point macOS
asks you to let PowerShell control System Events.

The tasks use any -OnSwitch script block saved with Set-LumosDefault.

Both tasks run as the current user at standard (non-elevated) privilege - Lumos only ever changes
current-user settings, so no administrator rights are required.

Returns the registered scheduled task(s), displayed with their schedule source and a summary of
the times that were registered (e.g.
to verify -FromNightLight or the automatic sunrise/sunset
lookup picked up what you expected) - the full underlying task, including its Triggers, is still
there to inspect if you need more detail.

## EXAMPLES

### EXAMPLE 1
```
Register-LumosScheduledTask -ExcludeApps -DarkWallpaper C:\Temp\dark.png -LightWallpaper C:\Temp\light.png
```

Creates scheduled tasks that switch just the OS theme to dark or light at the current local sunrise
and sunset, along with the specified light or dark wallpaper, keeping the trigger times themselves
up to date with sunrise/sunset as they change through the year.

### EXAMPLE 2
```
Register-LumosScheduledTask -Sunrise '07:00' -Sunset '19:00'
```

Creates a "Lumos" scheduled task that switches to the Light theme at 07:00 and the Dark theme at
19:00 every day, without looking up your location or registering a "Lumos-Maintenance" task.

### EXAMPLE 3
```
Register-LumosScheduledTask -SunsetOffset -30
```

Switches to the Light theme at sunrise, and to the Dark theme 30 minutes before sunset.

### EXAMPLE 4
```
Register-LumosScheduledTask -FromNightLight
```

Creates a "Lumos" scheduled task using whichever schedule Windows' own Night Light feature is
currently configured with, without looking up your location.

## PARAMETERS

### -Sunrise
Specify a fixed daily time to switch to the Light theme, instead of automatically looking up the
current sunrise for your location.
Must be specified together with -Sunset.
Since this time won't
need to stay current with the season, the "Lumos-Maintenance" task is not registered.

```yaml
Type: DateTime
Parameter Sets: (All)
Aliases:

Required: False
Position: 1
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### -Sunset
Specify a fixed daily time to switch to the Dark theme, instead of automatically looking up the
current sunset for your location.
Must be specified together with -Sunrise.
Since this time won't
need to stay current with the season, the "Lumos-Maintenance" task is not registered.

```yaml
Type: DateTime
Parameter Sets: (All)
Aliases:

Required: False
Position: 2
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### -FromNightLight
Use whichever schedule Windows' own Night Light feature (Settings \> System \> Display \> Night light)
is currently configured with, instead of automatically looking up sunrise/sunset for your location.
Cannot be combined with -Sunrise/-Sunset.
If Night Light is set to "Sunset to sunrise", the
"Lumos-Maintenance" task re-reads its times weekly, since they change with the season.
If it uses
"Set hours", that task is not registered - re-run this cmdlet if you later change those hours.
Windows only.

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
The number of minutes to move the calculated sunrise by: negative for earlier, positive for later.
Cannot be combined with -Sunrise/-Sunset or -FromNightLight.
Defaults to the value saved with
Set-LumosDefault -SunriseOffset, if any.

```yaml
Type: Int32
Parameter Sets: (All)
Aliases:

Required: False
Position: 3
Default value: (Get-LumosDefaultValue -Name 'SunriseOffset' -Value 0)
Accept pipeline input: False
Accept wildcard characters: False
```

### -SunsetOffset
The number of minutes to move the calculated sunset by: negative for earlier, positive for later.
Cannot be combined with -Sunrise/-Sunset or -FromNightLight.
Defaults to the value saved with
Set-LumosDefault -SunsetOffset, if any.

```yaml
Type: Int32
Parameter Sets: (All)
Aliases:

Required: False
Position: 4
Default value: (Get-LumosDefaultValue -Name 'SunsetOffset' -Value 0)
Accept pipeline input: False
Accept wildcard characters: False
```

### -ExcludeSystem
Exclude changing the System theme when switching to Dark/Light (Windows only) when the task runs.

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

### -RestartExplorer
Restart Explorer to apply the System theme change to the taskbar when the task runs, instead of the
default of broadcasting a WM_SETTINGCHANGE message (Windows only).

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

### -ExcludeApps
Exclude changing the Applications (where supported) theme when switching to Dark/Light (Windows only) when the task runs.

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

### -IncludeOfficeProPlus
Include changing the theme of Microsoft Office to Dark/Light (Windows only) when the task runs.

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

### -DarkWallpaper
Specify a path to use to modify the Desktop Wallpaper to when the task runs and switches to the Dark theme.

```yaml
Type: String
Parameter Sets: (All)
Aliases:

Required: False
Position: 5
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### -LightWallpaper
Specify a path to use to modify the Desktop Wallpaper to when the task runs and switches to the Light theme.

```yaml
Type: String
Parameter Sets: (All)
Aliases:

Required: False
Position: 6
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
