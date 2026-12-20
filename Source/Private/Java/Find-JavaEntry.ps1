function Find-JavaEntry {

    <#

    .SYNOPSIS
    Find a Java entry from a name or a Java version.

    .DESCRIPTION
    Find the Java entry of the inventory that has the given name.
    Else, find the entry with the latest update of the given Java feature version (e.g. 21).

    .PARAMETER Version
    Name of the Java entry, or Java feature version.

    .INPUTS
    None. You cannot pipe objects to Find-JavaEntry.

    .OUTPUTS
    InventoryEntry. The Java entry, or nothing if there is none.

    .EXAMPLE
    PS> Find-JavaEntry -Version 21

    Name          Path
    ----          ----
    jdk-21.0.13.1 C:\Users\me\.myjavamanager\packages\jdk-21.0.13.1+2

    Find the entry with the latest update of Java 21.

    #>

    [CmdletBinding()]
    param (
        [Parameter(
            Mandatory = $true,
            HelpMessage = "Name of the Java entry, or Java feature version"
        )]
        [string] $Version
    )

    process {
        $Inventory = New-Object -TypeName Inventory
        $Inventory.ReadFile()

        if ($Inventory.JavaEntryExists($Version)) {
            return $Inventory.GetJavaEntry($Version)
        }

        $Order = 0
        $Inventory.JavaEntries | Where-Object -FilterScript { Test-JavaHomeDirectory -Path $_.Path } | ForEach-Object -Process {
            # "jdk-21.0.13.1" -> 21.0.13.1
            [pscustomobject]@{ Entry = $_; Order = ($Order++); Version = [version] ((Get-JavaVersion -Path $_.Path) -replace "^\w+-") }
        } | Where-Object -FilterScript { "$($_.Version.Major)" -eq $Version } |
            # Same update from several vendors: the first one of the inventory (Sort-Object alone gives any of them in Windows PowerShell 5.1)
            Sort-Object -Property @{ Expression = "Version"; Descending = $true }, Order |
            Select-Object -First 1 -ExpandProperty Entry
    }
}
