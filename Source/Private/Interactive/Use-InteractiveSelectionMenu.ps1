function Use-InteractiveSelectionMenu {

    <#

    .SYNOPSIS
    Use interactive selection menu.

    .DESCRIPTION
    Use interactive selection menu with given items inside the PowerShell console.

    .PARAMETER Items
    List of items to add in the menu.

    .PARAMETER Header
    Menu header.

    .INPUTS
    None. You cannot pipe objects to Use-InteractiveSelectionMenu.

    .OUTPUTS
    System.String. The selected item, or nothing if the menu is closed with ESC.

    .EXAMPLE
    PS> Use-InteractiveSelectionMenu -Items @("item1", "item2", "item3")
    Select item:
    > item1
      item2
      item3

    Show interactive menu to select an item.

    .EXAMPLE
    PS> Use-InteractiveSelectionMenu -Items @("coffee", "tea") -Header "Pick your hot beverages"
    Pick your hot beverages
    > coffee
      tea

    Show interactive menu to select an item.

    #>

    [Diagnostics.CodeAnalysis.SuppressMessageAttribute("PSAvoidUsingWriteHost", "", Scope = "Function", Target = "*")]
    [OutputType([string])]
    [CmdletBinding()]
    param (
        [Parameter(
            Mandatory = $true,
            HelpMessage = "List of items to add in the menu"
        )]
        [array] $Items,

        [Parameter(
            HelpMessage = "Menu header"
        )]
        [string] $Header = "Select item:"
    )

    process {
        $Position = 0
        $First = 0

        try {
            [System.Console]::CursorVisible = $false
            # Show a part of the items when the console is too short for all of them
            $Height = [System.Math]::Max(1, [System.Math]::Min($Items.Length, [System.Console]::WindowHeight - 2))
            $Width = ($Items | ForEach-Object -Process { "$_".Length } | Measure-Object -Maximum).Maximum

            Write-Host $Header -ForegroundColor Gray
            while ($true) {
                # Print to console
                if ($Position -lt $First) { $First = $Position }
                elseif ($Position -ge $First + $Height) { $First = $Position - $Height + 1 }
                for ($i = $First; $i -lt $First + $Height; $i++) {
                    # Padded to erase the previous item of the line
                    $Text = "$($Items[$i])".PadRight($Width)
                    if ($i -eq $Position) {
                        Write-Host ">" $Text -ForegroundColor Yellow
                    }
                    else {
                        Write-Host " " $Text
                    }
                }

                $Host.UI.RawUI.FlushInputBuffer()
                switch ($Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown").VirtualKeyCode) {
                    { $_ -in 38, 75 } { $Position = [System.Math]::Max(0, $Position - 1) }  # UP ARROW, K
                    { $_ -in 40, 74 } { $Position = [System.Math]::Min($Items.Length - 1, $Position + 1) }  # DOWN ARROW, J
                    { $_ -in 33, 36 } { $Position = 0 }  # PAGE UP, HOME
                    { $_ -in 34, 35 } { $Position = $Items.Length - 1 }  # PAGE DOWN, END
                    13 { return $Items[$Position] }  # ENTER
                    27 { return }  # ESC
                }
                [System.Console]::SetCursorPosition(0, [System.Console]::CursorTop - $Height)
            }
        }
        finally {
            [System.Console]::CursorVisible = $true
        }
    }
}
