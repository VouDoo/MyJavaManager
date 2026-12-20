function Remove-JavaEntry {

    <#

    .SYNOPSIS
    Remove a Java entry.

    .DESCRIPTION
    Remove a Java entry from the inventory file.
    Optionally, also remove its Java home directory from the disk.
    With several entries, the ones that cannot be removed are kept, and reported at the end.

    .PARAMETER Name
    Names of the Java entries to remove from the inventory file. Wildcards are allowed. Without it, select the Java entry from a menu.

    .PARAMETER RemoveDirectory
    Also remove the Java home directory of the entry from the disk.
    The directory is removed before the entry; if it cannot be removed, the entry is kept.
    Nothing is removed if the directory is not a Java home directory, if it is the current JAVA_HOME, or if one of its files is in use.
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
    PS> Remove-JavaEntry -Name Zulu* -RemoveDirectory

    Remove several Java entries from the inventory file and their Java home directories from the disk.

    .LINK
    https://github.com/VouDoo/MyJavaManager/blob/main/docs/cmdlet-help/Remove-JavaEntry.md

    #>

    [OutputType([void])]
    [CmdletBinding(SupportsShouldProcess = $true)]
    param (
        [Parameter(
            Position = 0,
            ValueFromPipelineByPropertyName = $true,
            HelpMessage = "Names of the Java entries to remove from the inventory file"
        )]
        [ArgumentCompleter({
                # Completers may run outside the module scope: call the private function inside the module
                & (Get-Module -Name MyJavaManager | Select-Object -First 1) { Get-JavaEntryCompletion -WordToComplete $args[0] } $args[2]
            })]
        [SupportsWildcards()]
        [string[]] $Name,

        [Parameter(
            HelpMessage = "Also remove the Java home directory of the entry from the disk"
        )]
        [switch] $RemoveDirectory
    )

    begin {
        $ErrorActionPreference = "Stop"
        $Failures = @()
        $PreviewedNames = @()
    }

    process {
        # Without a name, Select-JavaEntry shows a menu
        $EntryNames = if (-not $Name) { "" } else {
            foreach ($Pattern in $Name) {
                $Inventory = New-Object -TypeName Inventory
                $MatchingNames = if ([WildcardPattern]::ContainsWildcardCharacters($Pattern)) {
                    try { $Inventory.ReadFile() } catch { Write-Debug -Message "The error is reported below." }
                    # An entry may have wildcard characters in its name, e.g. jdk[1]
                    if (-not $Inventory.JavaEntryExists($Pattern)) { $Inventory.JavaEntries | Where-Object -Property Name -Like $Pattern | Select-Object -ExpandProperty Name }
                }
                if ($MatchingNames) { $MatchingNames } else { $Pattern }
            }
        }

        foreach ($EntryName in $EntryNames) {
            # An entry that cannot be removed does not prevent the removal of the next ones: errors are reported at the end
            try {
                $Inventory = New-Object -TypeName Inventory
                $Inventory.ReadFile()

                $Entry = Select-JavaEntry -Inventory $Inventory -Name $EntryName
                if (-not $Entry) { return }
                $EntryName = $Entry.Name

                if ($RemoveDirectory) {
                    $OtherEntries = @($Inventory.JavaEntries | Where-Object -Property Name -NotIn (@($EntryName) + $PreviewedNames))
                    $Removal = Get-JavaHomeRemovalStatus -Path $Entry.Path -OtherEntries $OtherEntries

                    switch ($Removal.Status) {
                        "Missing" {
                            Write-Warning -Message ("Directory `"{0}`" does not exist. Only the Java entry will be removed." -f $Entry.Path)
                        }
                        "NotJavaHome" {
                            Write-Error -Message ("Java entry `"{0}`" is kept: directory `"{1}`" is not a Java home directory. Run without -RemoveDirectory to remove only the Java entry." -f $EntryName, $Entry.Path)
                        }
                        "InUse" {
                            Write-Error -Message ("Java entry `"{0}`" is kept: directory `"{1}`" is the current JAVA_HOME. Switch to another Java version first." -f $EntryName, $Entry.Path)
                        }
                        "Shared" {
                            Write-Warning -Message ("Directory `"{0}`" is also used by Java entries: {1}. Only the Java entry will be removed." -f $Entry.Path, ($Removal.SharedWith -join ", "))
                        }
                        "Removable" {
                            if ($PSCmdlet.ShouldProcess($Entry.Path, "Remove Java home directory")) {
                                # Rename first: it fails as a whole when a file is in use, instead of leaving an incomplete Java home directory
                                $DirectoryToRemove = "{0}.removing" -f $Entry.Path
                                try {
                                    Rename-Item -LiteralPath $Entry.Path -NewName (Split-Path -Path $DirectoryToRemove -Leaf) -Confirm:$false
                                }
                                catch {
                                    Write-Error -Message ("Java entry `"{0}`" is kept: cannot remove directory `"{1}`", which may be in use. {2}" -f $EntryName, $Entry.Path, $_.Exception.Message)
                                }
                                try {
                                    Remove-Item -LiteralPath $DirectoryToRemove -Recurse -Force -Confirm:$false
                                    Write-Information -MessageData ("Directory `"{0}`" removed." -f $Entry.Path)
                                }
                                catch {
                                    Write-Warning -Message ("Some files are left in `"{0}`": remove this directory manually. {1}" -f $DirectoryToRemove, $_.Exception.Message)
                                }
                            }
                        }
                    }
                }

                if ($PSCmdlet.ShouldProcess($Inventory.Path, "Remove Java entry '$EntryName' from the inventory file")) {
                    $Lock = $Inventory.Lock()
                    try {
                        $Inventory.ReadFile()
                        $Inventory.RemoveJavaEntry($EntryName)
                        $Inventory.SaveFile()
                    }
                    finally {
                        $Lock.Dispose()
                    }
                    Write-Information -MessageData "Java entry `"$EntryName`" removed."
                }
                elseif ($WhatIfPreference) {
                    # Still in the inventory, unlike in a real run: the next entries must not see it
                    $PreviewedNames += $EntryName
                }
            }
            catch {
                $Failures += $_.Exception.Message
            }
        }
    }

    end {
        if ($Failures) {
            try {
                Write-Error -Message ($Failures -join [System.Environment]::NewLine)
            }
            catch {
                Write-CommandError -Cmdlet $PSCmdlet -ErrorRecord $_
            }
        }
    }
}
