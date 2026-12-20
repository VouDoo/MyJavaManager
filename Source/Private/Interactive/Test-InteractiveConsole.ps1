function Test-InteractiveConsole {

    <#

    .SYNOPSIS
    Test if the console can show a menu.

    .DESCRIPTION
    Test if the console can show a menu and read the keys of the user. It cannot in a scheduled task, with -NonInteractive,
    when the input or the output is redirected, or in PowerShell ISE.

    .INPUTS
    None. You cannot pipe objects to Test-InteractiveConsole.

    .OUTPUTS
    System.Boolean. True if the console can show a menu.

    .EXAMPLE
    PS> Test-InteractiveConsole
    $true

    Test if the console can show a menu.

    #>

    [OutputType([bool])]
    [CmdletBinding()]
    param ()

    process {
        [Environment]::UserInteractive -and
        -not [System.Console]::IsInputRedirected -and
        -not [System.Console]::IsOutputRedirected -and
        -not ([Environment]::GetCommandLineArgs() -like "-noni*") -and
        $Host.Name -ne "Windows PowerShell ISE Host"
    }
}
