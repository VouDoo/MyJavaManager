function Add-JavaEntry {

    <#

    .SYNOPSIS
    Add a Java version that is already installed.

    .DESCRIPTION
    Add a Java version that is already installed to the inventory file, to use it with the other commands.

    .PARAMETER Path
    Path to the Java home directory to add as entry to the inventory file.

    .PARAMETER CustomName
    Custom name to set for the Java entry to add to the inventory file.

    .INPUTS
    System.Object. Objects with the Path and the Name of the Java entries, as returned by Find-Java.

    .OUTPUTS
    System.Void. None.

    .EXAMPLE
    PS> Add-JavaEntry -Path C:\path\to\java_home_directory

    Add a Java entry to the inventory, named after the Java version.

    .EXAMPLE
    PS> Add-JavaEntry -Path C:\path\to\java_home_directory -CustomName "MyJava"

    Add a Java entry to the inventory with a custom name.

    .EXAMPLE
    PS> Find-Java | Add-JavaEntry

    Add all the JDKs found on the computer to the inventory.

    .LINK
    https://github.com/VouDoo/MyJavaManager/blob/main/docs/cmdlet-help/Add-JavaEntry.md

    #>

    [OutputType([void])]
    [CmdletBinding(SupportsShouldProcess = $true)]
    param (
        [Parameter(
            Mandatory = $true,
            Position = 0,
            ValueFromPipelineByPropertyName = $true,
            HelpMessage = "Path to the Java home directory to add as entry to the inventory file"
        )]
        [ValidateNotNullOrEmpty()]
        [string] $Path,

        [Parameter(
            ValueFromPipelineByPropertyName = $true,
            HelpMessage = "Custom name to set for the Java entry to add to the inventory file"
        )]
        [ValidateNotNullOrEmpty()]
        [Alias("Name")]
        [string] $CustomName
    )

    begin {
        $ErrorActionPreference = "Stop"
    }

    process {
        try {
            # Resolve against the PowerShell location ($PWD, ~), not the .NET process working directory
            $Path = $PSCmdlet.GetUnresolvedProviderPathFromPSPath($Path)

            if (-not (Test-JavaHomeDirectory -Path $Path)) {
                Write-Error -Message "Path `"$Path`" is not a Java home directory."
            }

            $Version = Get-JavaVersion -Path $Path
            Write-Debug -Message "Java version is `"$Version`"."

            $Name = if ($CustomName) { $CustomName } else { $Version }
            Write-Debug -Message "Java entry will be set with name `"$Name`"."

            $Inventory = New-Object -TypeName Inventory
            $Inventory.ReadFile()

            $Inventory.AssertNewName($Name)

            if ($PSCmdlet.ShouldProcess($Inventory.Path, "Add Java entry '$Name' to inventory file")) {
                $Inventory.Lock()
                try {
                    $Inventory.ReadFile()
                    $Inventory.AssertNewName($Name)
                    $Inventory.AddJavaEntry($Name, $Path)
                    $Inventory.SaveFile()
                }
                finally {
                    $Inventory.Unlock()
                }
                Write-Information -MessageData "Java entry `"$Name`" added."

                # The project of the current location may need this Java version: let the next prompt switch to it,
                # unless another Java version was chosen in the meantime
                if ($env:JAVA_HOME -eq $script:AutoSwitchLastJavaHome) {
                    $script:AutoSwitchLocation = $null
                }
            }
        }
        catch {
            Write-CommandError -Cmdlet $PSCmdlet -ErrorRecord $_
        }
    }
}
