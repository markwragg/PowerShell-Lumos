Function Send-SettingChangeMessage {
    <#
        .SYNOPSIS
            Broadcasts the messages Windows itself sends when a theme setting changes, so running apps and
            the shell pick up the change immediately.

        .DESCRIPTION
            Sends the same WM_SETTINGCHANGE("ImmersiveColorSet") + WM_THEMECHANGED broadcast pair Windows'
            own Settings app sends when you change theme there - the taskbar, Start, Action Center and open
            File Explorer windows pick this up live, without restarting Explorer.

            Only call this once both the System and Apps theme values have been written. Up to 4.3.0 it was
            sent between the two, and open File Explorer windows often didn't repaint, most likely because
            they re-read the Apps value before it had changed. -RestartExplorer on
            Invoke-Lumos/Register-LumosScheduledTask remains as a fallback.

        .EXAMPLE
            Send-SettingChangeMessage
    #>
    [CmdletBinding()]
    Param()

    # Guarded so a second call within the same session (e.g. toggling the theme more than once interactively)
    # doesn't hit Add-Type's "type already exists" error.
    if (-not ('Win32SettingChange' -as [type])) {
        Add-Type -TypeDefinition @"
        using System;
        using System.Runtime.InteropServices;

        public class Win32SettingChange
        {
            [DllImport("user32.dll", SetLastError = true, CharSet = CharSet.Auto)]
            public static extern IntPtr SendMessageTimeout(IntPtr hWnd, uint Msg, UIntPtr wParam, string lParam, uint fuFlags, uint uTimeout, out UIntPtr lpdwResult);
        }
"@
    }

    $HWND_BROADCAST = [IntPtr]0xffff
    $WM_SETTINGCHANGE = 0x1A
    $WM_THEMECHANGED = 0x031A
    $SMTO_ABORTIFHUNG = 0x0002
    $Result = [UIntPtr]::Zero

    [void][Win32SettingChange]::SendMessageTimeout($HWND_BROADCAST, $WM_SETTINGCHANGE, [UIntPtr]::Zero, 'ImmersiveColorSet', $SMTO_ABORTIFHUNG, 5000, [ref]$Result)

    # WM_THEMECHANGED takes no meaningful wParam/lParam - $null marshals to a null pointer here, matching
    # the message's documented NULL/NULL contract.
    [void][Win32SettingChange]::SendMessageTimeout($HWND_BROADCAST, $WM_THEMECHANGED, [UIntPtr]::Zero, $null, $SMTO_ABORTIFHUNG, 5000, [ref]$Result)
}
