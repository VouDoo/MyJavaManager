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
    System.String. The selected item.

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
        $FirstPrint = $true
        $Position = 0
        $Entered = $false
        $Escaped = $false

        if ($Items.Length -gt 0) {
            try {
                [System.Console]::CursorVisible = $false
                # Show a part of the items when the console is too short for all of them
                $Height = [System.Math]::Max(1, [System.Math]::Min($Items.Length, [System.Console]::WindowHeight - 2))
                $Width = ($Items | ForEach-Object -Process { "$_".Length } | Measure-Object -Maximum).Maximum
                $First = 0

                Write-Host $Header -ForegroundColor Gray
                while (-not $Entered -and -not $Escaped) {
                    if (-not $FirstPrint) {
                        $Host.UI.RawUI.FlushInputBuffer()
                        $Key = $host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")

                        switch ($Key.VirtualKeyCode) {
                            <# Key mapping
                            38 = UP ARROW
                            75 = K
                            #>
                            { $_ -in 38, 75 -and $Position -gt 0 } { $Position-- }

                            <# Key mapping
                            40 = DOWN ARROW
                            74 = J
                            #>
                            { $_ -in 40, 74 -and $Position -lt $Items.Length - 1 } { $Position++ }

                            <# Key mapping
                            33 = PAGE UP
                            36 = HOME
                            #>
                            { $_ -in 33, 36 } { $Position = 0 }

                            <# Key mapping
                            34 = PAGE DOWN
                            35 = END
                            #>
                            { $_ -in 34, 35 } { $Position = $Items.Length - 1 }

                            <# Key mapping
                            13 = ENTER
                            #>
                            13 { $Entered = $true }

                            <# Key mapping
                            27 = ESC
                            #>
                            27 { $Escaped = $true }
                        }

                        $StartPosition = [System.Console]::CursorTop - $Height
                        [System.Console]::SetCursorPosition(0, $StartPosition)
                    }
                    else { $FirstPrint = $false }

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
                }
            }
            finally {
                [System.Console]::SetCursorPosition(0, $StartPosition + $Height)
                [System.Console]::CursorVisible = $true
            }
        }

        if ($Entered) {
            $Items[$Position]
        }
        else {
            $null
        }
    }
}
