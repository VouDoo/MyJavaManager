#
# Script module for module 'MyJavaManager'
#

#Requires -Version 5.1

# The module relies on the Windows Registry, user32.dll and java.exe: it is Windows-only.
# ($IsWindows does not exist in Windows PowerShell 5.1, which always runs on Windows.)
if ($PSVersionTable.PSEdition -eq "Core" -and -not $IsWindows) {
    throw "MyJavaManager only supports Windows."
}

# Show the messages of the commands by default. Set here and not in the commands, so that -InformationAction works.
$InformationPreference = "Continue"

# Move the inventory file of the versions before 0.9.0 to its current location
$OldInventoryFile = Join-Path -Path $HOME -ChildPath "MyJavaManager.json"
$InventoryFile = Join-Path -Path $HOME -ChildPath ".java_packages\inventory.json"
if ((Test-Path -LiteralPath $OldInventoryFile) -and -not (Test-Path -LiteralPath $InventoryFile)) {
    try {
        New-Item -Path (Split-Path -Path $InventoryFile -Parent) -ItemType Directory -Force -ErrorAction Stop | Out-Null
        Move-Item -LiteralPath $OldInventoryFile -Destination $InventoryFile -ErrorAction Stop
    }
    catch {
        Write-Warning -Message "Cannot move the inventory file `"$OldInventoryFile`" to `"$InventoryFile`": $($_.Exception.Message)"
    }
}
