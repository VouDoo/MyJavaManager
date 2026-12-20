function Get-JavaEntryCompletion {

    <#

    .SYNOPSIS
    Get the tab completions of a Java entry name.

    .DESCRIPTION
    Get the names of the Java entries of the inventory that start with the given word.
    Names with special characters (e.g. a space) are quoted.

    .PARAMETER WordToComplete
    Beginning of the name, as typed in the console (possibly with a quote).

    .INPUTS
    None. You cannot pipe objects to Get-JavaEntryCompletion.

    .OUTPUTS
    System.String. The names of the Java entries.

    .EXAMPLE
    PS> Get-JavaEntryCompletion -WordToComplete "my"
    MyJava17
    'my other java'

    Get the names of the Java entries that start with "my".

    #>

    [OutputType([string])]
    [CmdletBinding()]
    param (
        [Parameter(
            HelpMessage = "Beginning of the name"
        )]
        [string] $WordToComplete
    )

    process {
        $Prefix = $WordToComplete.Trim("'`"")
        Get-JavaEntry | Select-Object -ExpandProperty Name | Where-Object -FilterScript { $_ -like "$Prefix*" } | ForEach-Object -Process {
            if ($_ -match "[^\w.-]") { "'{0}'" -f $_.Replace("'", "''") } else { $_ }
        }
    }
}
