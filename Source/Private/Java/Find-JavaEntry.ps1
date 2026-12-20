function Find-JavaEntry {

    <#

    .SYNOPSIS
    Find a Java entry from a name or a Java version.

    .DESCRIPTION
    Find the Java entry of the inventory that has the given name.
    Else, find the entry with the given Java version: the latest update of 21, or exactly 21.0.2.

    .PARAMETER Version
    Name of the Java entry, or Java version.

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
            HelpMessage = "Name of the Java entry, or Java version"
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
            # "jdk-21.0.13.1" -> 21.0.13.1. Java 8 writes its update differently: 8.0.3920.8 is 8.0.392 (8u392)
            [pscustomobject]@{ Entry = $_; Order = ($Order++); Version = [version] ((Get-JavaVersion -Path $_.Path) -replace "^\w+-") }
        } | Where-Object -FilterScript {
            $Update = if ($_.Version.Major -eq 8) { "8.0.$($_.Version.Build / 10)" } else { "$($_.Version)" }
            $Version -in "$($_.Version.Major)", $Update, ($Update -replace "\.0$")
        } |
            # Same update from several vendors: the first one of the inventory (Sort-Object alone gives any of them in Windows PowerShell 5.1)
            Sort-Object -Property @{ Expression = "Version"; Descending = $true }, Order |
            Select-Object -First 1 -ExpandProperty Entry
    }
}
