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

# The vendors need TLS 1.2, which Windows PowerShell 5.1 does not use by default on old Windows versions
if ([System.Net.ServicePointManager]::SecurityProtocol -ne 0) {
    [System.Net.ServicePointManager]::SecurityProtocol = [System.Net.ServicePointManager]::SecurityProtocol -bor [System.Net.SecurityProtocolType]::Tls12
}

# Move the files of the previous versions to their current location.
# The packages stay in .java_packages: JAVA_HOME and other programs may use their paths.
$DataDirectory = Join-Path -Path $HOME -ChildPath ".myjavamanager"
foreach ($Move in @(
        @{ From = ".java_packages\inventory.json"; To = "inventory.json" }  # 0.9
        @{ From = "MyJavaManager.json"; To = "inventory.json" }  # Before 0.9.0
        @{ From = ".java_packages\providers"; To = "providers" }  # Before 0.10.0
    )) {
    $OldPath = Join-Path -Path $HOME -ChildPath $Move.From
    $NewPath = Join-Path -Path $DataDirectory -ChildPath $Move.To
    if ((Test-Path -LiteralPath $OldPath) -and -not (Test-Path -LiteralPath $NewPath)) {
        try {
            New-Item -Path $DataDirectory -ItemType Directory -Force -ErrorAction Stop | Out-Null
            Move-Item -LiteralPath $OldPath -Destination $NewPath -ErrorAction Stop
        }
        catch {
            Write-Warning -Message "Cannot move `"$OldPath`" to `"$NewPath`": $($_.Exception.Message)"
        }
    }
}
