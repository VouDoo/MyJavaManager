function Remove-JavaEntry {

    <#

    .SYNOPSIS
    Remove a Java entry.

    .DESCRIPTION
    Remove a Java entry from the inventory file.
    Optionally, also remove its Java home directory from the disk.
    With several entries from the pipeline, the ones that cannot be removed are kept, and reported at the end.

    .PARAMETER Name
    Name of the Java entry to remove from the inventory file.

    .PARAMETER RemoveDirectory
    Also remove the Java home directory of the entry from the disk.
    The directory is removed before the entry; if it cannot be removed, the entry is kept.
    Nothing is removed if the directory is not a Java home directory or if it is the current JAVA_HOME.
    The directory is kept (only the entry is removed) if other Java entries use it.

    .INPUTS
    System.Object. Java entry objects, as returned by Get-JavaEntry.

    .OUTPUTS
    System.Void. None.

    .EXAMPLE
    PS> Remove-JavaEntry -Name undesired_java

    Remove a Java entry with defined name from the inventory file.

    .EXAMPLE
    PS> Remove-JavaEntry -Name jdk-11.0.13.0 -RemoveDirectory

    Remove a Java entry from the inventory file and its Java home directory from the disk.

    .EXAMPLE
    PS> Get-JavaEntry | Where-Object -Property Name -Like "Zulu*" | Remove-JavaEntry -RemoveDirectory

    Remove several Java entries from the inventory file and their Java home directories from the disk.

    #>

    [OutputType([void])]
    [CmdletBinding(SupportsShouldProcess = $true)]
    param (
        [Parameter(
            Position = 0,
            ValueFromPipelineByPropertyName = $true,
            HelpMessage = "Name of the Java entry to remove from the inventory file"
        )]
        [ArgumentCompleter({
                # Completers may run outside the module scope: call the private function inside the module
                & (Get-Module -Name MyJavaManager | Select-Object -First 1) { Get-JavaEntryCompletion -WordToComplete $args[0] } $args[2]
            })]
        [string] $Name,

        [Parameter(
            HelpMessage = "Also remove the Java home directory of the entry from the disk"
        )]
        [switch] $RemoveDirectory
    )

    begin {
        $InformationPreference = "Continue"
        $ErrorActionPreference = "Stop"
        $Failures = @()
        $PreviewedNames = @()
    }

    process {
        # An entry that cannot be removed does not prevent the removal of the next ones: errors are reported at the end
        try {
            $Inventory = New-Object -TypeName Inventory

            if (-not $Inventory.FileExists()) {
                Write-Error -Message "The inventory file does not exist."
            }

            $Inventory.ReadFile()

            if (-not $Inventory.JavaEntries) {
                Write-Error -Message "There is no Java entry in the inventory."
            }

            $JavaEntryNames = @()
            $Inventory.JavaEntries | ForEach-Object -Process {
                $JavaEntryNames += $_.Name
            }

            if (-not $Name) {
                if ([Environment]::UserInteractive) {
                    $Name = Use-InteractiveSelectionMenu -Items $JavaEntryNames -Header "Select Java entry:"
                    if (-not $Name) { return }
                }
                else {
                    Write-Error -Message "Parameter `"Name`" cannot be an empty string."
                }
            }

            if (-not $Inventory.JavaEntryExists($Name)) {
                Write-Error -Message "Java entry with name `"$Name`" does not exist."
            }

            if ($RemoveDirectory) {
                $Entry = $Inventory.GetJavaEntry($Name)
                $OtherEntries = @($Inventory.JavaEntries | Where-Object -Property Name -NotIn (@($Entry.Name) + $PreviewedNames))
                $Removal = Get-JavaHomeRemovalStatus -Path $Entry.Path -OtherEntries $OtherEntries

                switch ($Removal.Status) {
                    "Missing" {
                        Write-Warning -Message ("Directory `"{0}`" does not exist. Only the Java entry will be removed." -f $Entry.Path)
                    }
                    "NotJavaHome" {
                        Write-Error -Message ("Java entry `"{0}`" is kept: directory `"{1}`" is not a Java home directory. Run without -RemoveDirectory to remove only the Java entry." -f $Entry.Name, $Entry.Path)
                    }
                    "InUse" {
                        Write-Error -Message ("Java entry `"{0}`" is kept: directory `"{1}`" is the current JAVA_HOME. Switch to another Java version first." -f $Entry.Name, $Entry.Path)
                    }
                    "Shared" {
                        Write-Warning -Message ("Directory `"{0}`" is also used by Java entries: {1}. Only the Java entry will be removed." -f $Entry.Path, ($Removal.SharedWith -join ", "))
                    }
                    "Removable" {
                        if ($PSCmdlet.ShouldProcess($Entry.Path, "Remove Java home directory")) {
                            # Rename first: it fails as a whole when a file is in use, instead of leaving an incomplete Java home directory
                            $DirectoryToRemove = "{0}.removing" -f $Entry.Path
                            try {
                                Rename-Item -LiteralPath $Entry.Path -NewName (Split-Path -Path $DirectoryToRemove -Leaf)
                            }
                            catch {
                                Write-Error -Message ("Java entry `"{0}`" is kept: cannot remove directory `"{1}`", which may be in use. {2}" -f $Entry.Name, $Entry.Path, $_.Exception.Message)
                            }
                            try {
                                Remove-Item -LiteralPath $DirectoryToRemove -Recurse -Force
                                Write-Information -MessageData ("Directory `"{0}`" removed." -f $Entry.Path)
                            }
                            catch {
                                Write-Warning -Message ("Some files are left in `"{0}`": remove this directory manually. {1}" -f $DirectoryToRemove, $_.Exception.Message)
                            }
                        }
                    }
                }
            }

            if ($PSCmdlet.ShouldProcess($Inventory.Path, "Remove Java entry '$Name' from the inventory file")) {
                $Inventory.RemoveJavaEntry($Name)
                $Inventory.SaveFile()
                Write-Information -MessageData "Java entry `"$Name`" removed."
            }
            elseif ($WhatIfPreference) {
                # Still in the inventory, unlike in a real run: the next entries must not see it
                $PreviewedNames += $Name
            }
        }
        catch {
            $Failures += $_.Exception.Message
        }
    }

    end {
        if ($Failures) {
            Write-Error -Message ($Failures -join [System.Environment]::NewLine)
        }
    }
}
