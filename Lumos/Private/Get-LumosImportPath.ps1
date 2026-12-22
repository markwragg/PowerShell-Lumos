Function Get-LumosImportPath {
    <#
        .SYNOPSIS
            Returns the path a scheduled task should import Lumos from.

        .DESCRIPTION
            PowerShell Gallery installs go in a folder per version (...\Modules\Lumos\4.3.0). Importing the
            parent folder instead loads the newest installed version, so the task follows upgrades rather than
            being tied to the version that registered it (and breaking if that version is uninstalled).

        .EXAMPLE
            Get-LumosImportPath
    #>
    [CmdletBinding()]
    Param(
        [string]
        $ModulePath = $ExecutionContext.SessionState.Module.Path
    )

    $ModuleFolder = Split-Path -Path $ModulePath -Parent
    $ParentFolder = Split-Path -Path $ModuleFolder -Parent

    if (((Split-Path -Path $ModuleFolder -Leaf) -as [version]) -and (Split-Path -Path $ParentFolder -Leaf) -eq 'Lumos') {
        $ParentFolder
    }
    else {
        $ModulePath
    }
}
