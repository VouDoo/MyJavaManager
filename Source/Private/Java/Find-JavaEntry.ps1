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
            [pscustomobject]@{
                Entry   = $_
                Version = Get-JavaUpdate -Path $_.Path
                IsExact = $_.Path -like "*\.myjavamanager\exact\*"
                Order   = ($Order++)
            }
        } | Where-Object -FilterScript { $Version -in "$($_.Version.Major)", "$($_.Version)", ("$($_.Version)" -replace "\.0$") } |
            # Same update twice: for 21, not the one installed with an exact version, which Update-Java never updates. For 21.0.2, this one.
            # Then the first one of the inventory (Sort-Object alone gives any of them in Windows PowerShell 5.1)
            Sort-Object -Property @{ Expression = "Version"; Descending = $true }, @{ Expression = "IsExact"; Descending = $Version -match "\." }, Order |
            Select-Object -First 1 -ExpandProperty Entry
    }
}
