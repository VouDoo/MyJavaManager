function Select-JavaEntry {

    <#

    .SYNOPSIS
    Select a Java entry of an inventory.

    .DESCRIPTION
    Get the Java entry that has the given name, or the one picked from a menu when there is no name.
    Fail when there is no such entry.

    .PARAMETER Inventory
    Inventory, already read from its file.

    .PARAMETER Name
    Name of the Java entry.

    .INPUTS
    None. You cannot pipe objects to Select-JavaEntry.

    .OUTPUTS
    InventoryEntry. The Java entry, or nothing if the menu is closed with ESC.

    .EXAMPLE
    PS> Select-JavaEntry -Inventory $Inventory -Name MyJava17

    Get the Java entry named MyJava17.

    #>

    [CmdletBinding()]
    param (
        [Parameter(
            Mandatory = $true,
            HelpMessage = "Inventory, already read from its file"
        )]
        [Inventory] $Inventory,

        [Parameter(
            HelpMessage = "Name of the Java entry"
        )]
        [string] $Name
    )

    process {
        if (-not $Inventory.JavaEntries) {
            Write-Error -Message "There is no Java entry in the inventory. Add one with Install-Java or Add-JavaEntry." -ErrorAction Stop
        }

        if (-not $Name) {
            if (-not (Test-InteractiveConsole)) {
                Write-Error -Message "This console cannot show a menu: give the name of the Java entry with -Name." -ErrorAction Stop
            }
            $Name = Use-InteractiveSelectionMenu -Items $Inventory.JavaEntries.Name -Header "Select Java entry:"
            if (-not $Name) { return }
        }

        if (-not $Inventory.JavaEntryExists($Name)) {
            Write-Error -Message "Java entry with name `"$Name`" does not exist." -ErrorAction Stop
        }

        $Inventory.GetJavaEntry($Name)
    }
}
