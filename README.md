# PowerShell-Lumos

[<img src="lumos-logo.png" align="right" width="100">](https://www.powershellgallery.com/packages/Lumos)

[![Build Status](https://github.com/markwragg/PowerShell-Lumos/actions/workflows/build.yml/badge.svg)](https://github.com/markwragg/PowerShell-Lumos/actions/workflows/build.yml)
![coverage](https://img.shields.io/badge/coverage-98%25-brightgreen.svg)
[![PowerShell Gallery Version](https://img.shields.io/powershellgallery/v/lumos?label=PS%20Gallery)](https://www.powershellgallery.com/packages/lumos)
[![PowerShell Gallery Downloads](https://img.shields.io/powershellgallery/dt/lumos?color=D3D3D3)](https://www.powershellgallery.com/packages/lumos)


A PowerShell module for switching Windows 10/11, macOS and Linux (GNOME or KDE) between light and dark themes depending on whether it is day or night.

> [!WARNING]
> **Breaking change for Windows users:** Lumos version 4.0+: Running `Invoke-Lumos` with no switches used to automatically pick Dark/Light based on your location and time of day on Windows. It now toggles to the opposite of whatever theme is currently active instead (matching the existing macOS behavior). Use the new `-Auto` switch to get the old automatic behavior back.
>
> If you previously ran `Register-LumosScheduledTask`, **re-run it** to re-create the scheduled task - the existing task was created using the old default behavior and won't pick up `-Auto` on its own.
>
> As of Lumos version 4.1, you can now run `Set-LumosDefault -Auto` to save `-Auto` as the default behaviour
> for `Invoke-Lumos`.

__Windows:__

<img src="https://github.com/markwragg/PowerShell-Lumos/raw/master/assets/Invoke-Lumos-Windows.webp" data-canonical-src="https://gyazo.com/eb5c5741b6a9a16c692170a41a49c858.png" width="600" />

__macOS:__

![Invoke-Lumos](assets/Invoke-Lumos-macOS.webp)

This module is published in the PowerShell Gallery, so can be installed via:

```PowerShell
Install-Module Lumos
```

## Usage

You can manually trigger Lumos as follows:

```PowerShell
Invoke-Lumos
```

On Windows, macOS and Linux (GNOME or KDE), using `Invoke-Lumos` with no switches will switch the theme to its alternate, i.e. if it's Light it will switch to Dark and if Dark switch to Light.

You can also simply use the alias `Lumos`.

You can explicitly specify whether you want the Dark or Light modes on Windows 10/11, macOS and Linux (GNOME or KDE) with the following switches:

```PowerShell
Invoke-Lumos -Dark

Invoke-Lumos -Light
```

Or, since `Dark`/`Light`/`Auto` are also available via a single positional `-Mode` argument, more concisely with the `Lumos` alias:

```PowerShell
Lumos Dark

Lumos Light
```

Or you can have Lumos decide automatically, based on your location (determined from your public IP address) and whether it is currently before or after sunrise/sunset there:

```PowerShell
Invoke-Lumos -Auto
```

Sunrise and sunset are calculated on your own machine. If you'd rather Lumos didn't look up your location (or it's wrong, e.g. because you use a VPN), save it once and no network access is needed at all:

```PowerShell
Set-LumosDefault -Latitude 51.5074 -Longitude -0.1278
```

You can also specify the times yourself:

```PowerShell
Invoke-Lumos -Auto -Sunrise '07:00' -Sunset '19:00'
```

Or move the calculated times by a number of minutes, for example to go dark 30 minutes before sunset:

```PowerShell
Invoke-Lumos -Auto -SunsetOffset -30
```

If the sun is down, the theme will be set to dark. If the sun is up, the theme will be set to light. `-Auto` works the same way on Windows, macOS and Linux.

By default the cmdlet will change both the System and Application themes, but on Windows 10/11 if you'd like to just change one of these you can exclude the other by using these switches:

```PowerShell
Invoke-Lumos -Dark -ExcludeSystem

Invoke-Lumos -Light -ExcludeApps
```
These switches are not available on macOS or Linux.

If you'd like your wallpaper to change with the theme (on Windows 10/11, macOS or Linux), you can specify a path to these:

```PowerShell
Invoke-Lumos -Dark -DarkWallpaper c:\wallpaper\dark.png

Invoke-Lumos -Light -LightWallpaper /Users/markwragg/Pictures/light.jpg
```

If you'd like change the theme of your Office ProPlus installation on Windows 10/11, you can pass the `-IncludeOfficeProPlus` flag. It will update your Office Clients to switch to either the Dark or Light mode. Note that it requires a restart of your Office Applications before it takes effect.

```PowerShell
Invoke-Lumos -Dark -IncludeOfficeProPlus
```

On Windows, Lumos changes the System and Apps themes and then broadcasts the same `WM_SETTINGCHANGE`/`WM_THEMECHANGED` messages Windows' own Settings app sends, rather than restarting Explorer. This updates the taskbar, Start, Action Center and any File Explorer windows you already have open. If something still doesn't update on your system, add `-RestartExplorer` to restart Explorer instead:

```PowerShell
Invoke-Lumos -Dark -RestartExplorer
```

On Linux, Lumos supports the GNOME desktop (the default on Ubuntu, Fedora, Debian and others) and KDE Plasma 5.21 or later. On GNOME it sets `org.gnome.desktop.interface color-scheme` with `gsettings`. On KDE it switches between the `BreezeDark` and `BreezeLight` color schemes with `plasma-apply-colorscheme`, and leaves the rest of your global theme alone. On other desktop environments (XFCE, etc.) `Invoke-Lumos` throws if `gsettings` isn't found, rather than silently doing nothing.

To see what Lumos would do without changing anything, use `-WhatIf`. To find out what it did, use `-PassThru`:

```PowerShell
Invoke-Lumos -Auto -WhatIf

Invoke-Lumos -Auto -PassThru
```

## Current theme and next switch

`Get-Lumos` shows the current theme, the sunrise and sunset times and location in use and, if you've [scheduled](#scheduling) Lumos, when the theme will next change:

```
Theme          : Light
AppsTheme      : Light
Scheduled      : True
ScheduleSource : Location
NextSwitch     : 23/12/2026 15:59:16
NextTheme      : Dark
Sunrise        : 23/12/2026 08:07:14
Sunset         : 23/12/2026 15:59:16
Latitude       : 51.5074
Longitude      : -0.1278
LocationSource : Saved
```

## Running your own code on each switch

Use `-OnSwitch` to run a script block whenever Lumos applies a theme, for example to change an app that doesn't follow the OS. It's passed `Dark` or `Light`. Save it as a default and it also runs when Lumos is scheduled. This example changes the VS Code theme on Windows:

```PowerShell
Set-LumosDefault -OnSwitch {
    param($Theme)

    $Path = "$env:APPDATA\Code\User\settings.json"
    $ColorTheme = if ($Theme -eq 'Dark') { 'Default Dark Modern' } else { 'Default Light Modern' }

    $Settings = [IO.File]::ReadAllText($Path) -replace '("workbench\.colorTheme"\s*:\s*)"[^"]*"', "`$1`"$ColorTheme`""
    [IO.File]::WriteAllText($Path, $Settings)
}
```

The script block is saved as text, so it can't use variables or functions from the session you saved it in. It runs every time Lumos applies a theme, even if that theme was already active. Skip it for one run with `Invoke-Lumos -OnSwitch {}`, or remove it with `Set-LumosDefault -OnSwitch {}`.

## Defaults

If you find yourself passing the same switches to `Invoke-Lumos` every time, you can save them as defaults instead, so you don't have to specify them again:

```PowerShell
Set-LumosDefault -Auto -RestartExplorer -DarkWallpaper c:\wallpaper\dark.png -LightWallpaper c:\wallpaper\light.png
```

`Invoke-Lumos` then uses these automatically whenever the corresponding switch isn't explicitly specified - explicitly passing a switch (e.g. `Invoke-Lumos -RestartExplorer:$false`) always overrides the saved default for that call. You can save a default for `-Auto`, `-ExcludeSystem`, `-RestartExplorer`, `-IncludeOfficeProPlus`, `-ExcludeApps`, `-DarkWallpaper`, `-LightWallpaper`, `-SunriseOffset`, `-SunsetOffset`, `-OnSwitch`, and your `-Latitude` and `-Longitude`.

You can view your currently saved defaults with:

```PowerShell
Get-LumosDefault
```

And remove them all, restoring the module's built-in behavior, with:

```PowerShell
Set-LumosDefault -Reset
```

Defaults are saved to a `.lumos` folder in your user profile directory (`~/.lumos`), so they survive a module upgrade.

## Scheduling

> [!IMPORTANT]
> If you registered the scheduled task with Lumos 4.3.0 or earlier, **re-run `Register-LumosScheduledTask`** with the same parameters after upgrading. Older tasks could apply the wrong theme at sunrise/sunset, and didn't run on battery power.

If you'd like to automatically switch between Light and Dark mode based on your local sunrise/sunset times, you can use the following cmdlet to schedule it on Windows 10/11, macOS or Linux:

```PowerShell
Register-LumosScheduledTask
```

This registers a "Lumos" scheduled task that runs `Invoke-Lumos` twice a day, at your local sunrise and sunset, plus a second "Lumos-Maintenance" task that runs once a week to keep those times current as sunrise/sunset drift through the year. Both tasks run as your own (non-administrator) user account.

These are scheduled tasks on Windows, launchd agents on macOS and systemd user timers on Linux. All of them catch up if your computer was asleep or turned off at sunrise or sunset. On macOS that means Lumos also applies the right theme each time you log in, and as soon as you register it. macOS will then ask you to let PowerShell control System Events, which Lumos needs to change the theme.

You can specify the same wallpapers and offsets as for `Invoke-Lumos`, and on Windows any of its other theme switches too. An `-OnSwitch` script block has to be saved with `Set-LumosDefault` instead. For example:

```PowerShell
Register-LumosScheduledTask -ExcludeApps -DarkWallpaper c:\wallpaper\dark.png -LightWallpaper c:\wallpaper\light.png

Register-LumosScheduledTask -SunsetOffset -30
```

If you'd rather not have Lumos look up your location, you can specify fixed daily times yourself with `-Sunrise`/`-Sunset`, or reuse whatever schedule Windows' own Night Light feature (Settings > System > Display > Night light) is already configured with via `-FromNightLight` (Windows only). Fixed times don't need to be kept in sync with the season, so the "Lumos-Maintenance" task isn't registered for them (and is removed if one was already registered from a previous, non-fixed run) - re-run the cmdlet if you want to pick up a later change. The exception is a Night Light schedule set to "Sunset to sunrise", which that task re-reads every week:

```PowerShell
Register-LumosScheduledTask -Sunrise '07:00' -Sunset '19:00'

Register-LumosScheduledTask -FromNightLight
```

`Register-LumosScheduledTask` returns the scheduled task(s) it registered, showing the source and times that were used, so you can confirm what was set up:

```
TaskName           Source       Schedule                           State
--------           ------       --------                           -----
Lumos              Location     Light 07:00, Dark 19:00            Ready
Lumos-Maintenance  Location     Weekly Wednesday 13:00             Ready
```

You can check on the scheduled tasks later, or remove them, with:

```PowerShell
Get-LumosScheduledTask

Unregister-LumosScheduledTask
```
