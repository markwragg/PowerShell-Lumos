# Invoke-Lumos

## SYNOPSIS
Sets the Windows, Mac or Linux (GNOME or KDE) Theme to light or dark mode.

## SYNTAX

### Mode (Default)
```
Invoke-Lumos [[-Mode] <String>] [-Sunrise <DateTime>] [-Sunset <DateTime>] [-SunriseOffset <Int32>]
 [-SunsetOffset <Int32>] [-ExcludeSystem] [-RestartExplorer] [-IncludeOfficeProPlus] [-ExcludeApps]
 [-DarkWallpaper <String>] [-LightWallpaper <String>] [-OnSwitch <ScriptBlock>] [-PassThru]
 [-ProgressAction <ActionPreference>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

### Dark
```
Invoke-Lumos [-Dark] [-ExcludeSystem] [-RestartExplorer] [-IncludeOfficeProPlus] [-ExcludeApps]
 [-DarkWallpaper <String>] [-LightWallpaper <String>] [-OnSwitch <ScriptBlock>] [-PassThru]
 [-ProgressAction <ActionPreference>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

### Light
```
Invoke-Lumos [-Light] [-ExcludeSystem] [-RestartExplorer] [-IncludeOfficeProPlus] [-ExcludeApps]
 [-DarkWallpaper <String>] [-LightWallpaper <String>] [-OnSwitch <ScriptBlock>] [-PassThru]
 [-ProgressAction <ActionPreference>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

### Auto
```
Invoke-Lumos [-Auto] [-Sunrise <DateTime>] [-Sunset <DateTime>] [-SunriseOffset <Int32>]
 [-SunsetOffset <Int32>] [-ExcludeSystem] [-RestartExplorer] [-IncludeOfficeProPlus] [-ExcludeApps]
 [-DarkWallpaper <String>] [-LightWallpaper <String>] [-OnSwitch <ScriptBlock>] [-PassThru]
 [-ProgressAction <ActionPreference>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## DESCRIPTION
Use this cmdlet to change the theme on Windows 10/11, macOS or Linux (GNOME or KDE Plasma) to the
light or dark theme, either as specified by parameters, automatically based on your location and
whether it is currently before or after sunrise/sunset (-Auto), or (if none of those are
specified) by toggling to whichever theme isn't currently active.

## EXAMPLES

### EXAMPLE 1
```
Invoke-Lumos -Dark -DarkWallpaper ./dark-wallpaper.png
```

Switches the OS theme to the Dark theme and specified Wallpaper.

### EXAMPLE 2
```
Invoke-Lumos -Light -LightWallpaper ./light-wallpaper.png
```

Switches the OS theme to the Light theme and specified Wallpaper.

### EXAMPLE 3
```
Invoke-Lumos -Dark -ExcludeApps
```

Switches the OS theme to Dark, but (on Windows only) does not change the theme of apps that support
Dark/Light theme.

### EXAMPLE 4
```
Invoke-Lumos -Dark -RestartExplorer
```

Switches the OS theme to Dark and restarts Explorer (Windows only) to apply the change to the
taskbar, instead of the default of broadcasting a WM_SETTINGCHANGE message.

### EXAMPLE 5
```
Invoke-Lumos -Auto
```

Switches to either the Dark or Light theme, dependent on your current location and time of day.

### EXAMPLE 6
```
Invoke-Lumos -Auto -Sunrise '07:00' -Sunset '19:00'
```

Switches to the Light theme between 07:00 and 19:00, or the Dark theme at any other time.

### EXAMPLE 7
```
Invoke-Lumos -Auto -SunsetOffset -30
```

Switches to the Dark theme from 30 minutes before sunset until sunrise, or else to the Light theme.

### EXAMPLE 8
```
Invoke-Lumos -Auto -WhatIf
```

Shows which theme would be applied, without changing anything.

### EXAMPLE 9
```
Invoke-Lumos -Dark -OnSwitch { param($Theme) "Switched to $Theme" | Add-Content ~/lumos.log }
```

Switches the OS theme to Dark, then runs the script block with 'Dark' as its argument.

### EXAMPLE 10
```
Invoke-Lumos
```

Switches the current theme to its alternate, i.e.
if it's Light it will switch to Dark and if
Dark switch to Light.

### EXAMPLE 11
```
Lumos Dark
```

Switches the OS theme to Dark, using the 'lumos' alias and the positional -Mode parameter.

## PARAMETERS

### -Mode
Specify 'Dark', 'Light' or 'Auto' as a positional argument, as an alternative to the -Dark,
-Light and -Auto switches (e.g.
\`Lumos Dark\`).

```yaml
Type: String
Parameter Sets: Mode
Aliases:

Required: False
Position: 1
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### -Dark
Switch to the Dark OS theme.

```yaml
Type: SwitchParameter
Parameter Sets: Dark
Aliases:

Required: False
Position: Named
Default value: False
Accept pipeline input: False
Accept wildcard characters: False
```

### -Light
Switch to the Light OS theme.

```yaml
Type: SwitchParameter
Parameter Sets: Light
Aliases:

Required: False
Position: Named
Default value: False
Accept pipeline input: False
Accept wildcard characters: False
```

### -Auto
Switch to the Dark or Light OS theme automatically, based on your current location (as saved with
Set-LumosDefault -Latitude/-Longitude, or else determined via your public IP address) and whether
it is currently before or after sunrise/sunset there.
Defaults to the value saved with Set-LumosDefault -Auto, if any.

```yaml
Type: SwitchParameter
Parameter Sets: Auto
Aliases:

Required: False
Position: Named
Default value: (Get-LumosDefaultValue -Name 'Auto' -Value $false)
Accept pipeline input: False
Accept wildcard characters: False
```

### -Sunrise
The time of day to use as sunrise when choosing the theme automatically, instead of calculating it
for your location.
Must be specified together with -Sunset, and implies -Auto.

```yaml
Type: DateTime
Parameter Sets: Mode, Auto
Aliases:

Required: False
Position: Named
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### -Sunset
The time of day to use as sunset when choosing the theme automatically, instead of calculating it
for your location.
Must be specified together with -Sunrise, and implies -Auto.

```yaml
Type: DateTime
Parameter Sets: Mode, Auto
Aliases:

Required: False
Position: Named
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### -SunriseOffset
The number of minutes to move the calculated sunrise by: negative for earlier, positive for later.
Implies -Auto, and can't be combined with -Sunrise/-Sunset.
Defaults to the value saved with
Set-LumosDefault -SunriseOffset, if any.

```yaml
Type: Int32
Parameter Sets: Mode, Auto
Aliases:

Required: False
Position: Named
Default value: (Get-LumosDefaultValue -Name 'SunriseOffset' -Value 0)
Accept pipeline input: False
Accept wildcard characters: False
```

### -SunsetOffset
The number of minutes to move the calculated sunset by: negative for earlier, positive for later.
Implies -Auto, and can't be combined with -Sunrise/-Sunset.
Defaults to the value saved with
Set-LumosDefault -SunsetOffset, if any.

```yaml
Type: Int32
Parameter Sets: Mode, Auto
Aliases:

Required: False
Position: Named
Default value: (Get-LumosDefaultValue -Name 'SunsetOffset' -Value 0)
Accept pipeline input: False
Accept wildcard characters: False
```

### -ExcludeSystem
Exclude changing the System theme when switching to Dark/Light (Windows only).
Defaults to the
value saved with Set-LumosDefault -ExcludeSystem, if any.

```yaml
Type: SwitchParameter
Parameter Sets: (All)
Aliases:

Required: False
Position: Named
Default value: (Get-LumosDefaultValue -Name 'ExcludeSystem' -Value $false)
Accept pipeline input: False
Accept wildcard characters: False
```

### -RestartExplorer
Restart Explorer to apply the theme change (Windows only), instead of the default of broadcasting a
WM_SETTINGCHANGE/WM_THEMECHANGED message.
The broadcast normally updates the taskbar and any open
File Explorer windows, so only use this if something still doesn't update on your system.
Has no
effect with -ExcludeSystem.
Defaults to the value saved with Set-LumosDefault -RestartExplorer,
if any.

```yaml
Type: SwitchParameter
Parameter Sets: (All)
Aliases:

Required: False
Position: Named
Default value: (Get-LumosDefaultValue -Name 'RestartExplorer' -Value $false)
Accept pipeline input: False
Accept wildcard characters: False
```

### -IncludeOfficeProPlus
Include changing the theme of Microsoft Office to Dark/Light (Windows only).
Defaults to the
value saved with Set-LumosDefault -IncludeOfficeProPlus, if any.

```yaml
Type: SwitchParameter
Parameter Sets: (All)
Aliases:

Required: False
Position: Named
Default value: (Get-LumosDefaultValue -Name 'IncludeOfficeProPlus' -Value $false)
Accept pipeline input: False
Accept wildcard characters: False
```

### -ExcludeApps
Exclude changing the Applications (where supported) theme when switching to Dark/Light (Windows
only).
Defaults to the value saved with Set-LumosDefault -ExcludeApps, if any.

```yaml
Type: SwitchParameter
Parameter Sets: (All)
Aliases:

Required: False
Position: Named
Default value: (Get-LumosDefaultValue -Name 'ExcludeApps' -Value $false)
Accept pipeline input: False
Accept wildcard characters: False
```

### -DarkWallpaper
Specify a path to use to modify the Desktop Wallpaper to when switching to the Dark theme.
Defaults to the value saved with Set-LumosDefault -DarkWallpaper, if any.

```yaml
Type: String
Parameter Sets: (All)
Aliases:

Required: False
Position: Named
Default value: (Get-LumosDefaultValue -Name 'DarkWallpaper' -Value $null)
Accept pipeline input: False
Accept wildcard characters: False
```

### -LightWallpaper
Specify a path to use to modify the Desktop Wallpaper to when switching to the Light theme.
Defaults to the value saved with Set-LumosDefault -LightWallpaper, if any.

```yaml
Type: String
Parameter Sets: (All)
Aliases:

Required: False
Position: Named
Default value: (Get-LumosDefaultValue -Name 'LightWallpaper' -Value $null)
Accept pipeline input: False
Accept wildcard characters: False
```

### -OnSwitch
A script block to run after the theme has been applied, for example to change the theme of an app
that doesn't follow the OS.
It is passed the name of the theme, 'Dark' or 'Light', and runs every
time Lumos applies a theme, even if that theme was already active.
Any output is only shown with
-Verbose.
Defaults to the script block saved with Set-LumosDefault -OnSwitch, if any.
Use
-OnSwitch {} to not run it this time.

```yaml
Type: ScriptBlock
Parameter Sets: (All)
Aliases:

Required: False
Position: Named
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### -PassThru
Return an object with the theme that was applied, whether that was a change, and the wallpaper
that was set, if any.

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
