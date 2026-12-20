<#

.SYNOPSIS
End-to-end tests of MyJavaManager on Windows.

.DESCRIPTION
Run the commands of the module for real: download JDKs (from the built-in providers and the examples of docs/providers.md), change JAVA_HOME and the Path
in the User, Process and Machine scopes, and remove directories.
These tests change the system, so they are meant for disposable CI machines (GitHub Actions) only.

.PARAMETER ModulePath
Path to the manifest (.psd1) of the built module.

.PARAMETER Arm64Only
Only check that the downloaded Java package matches an ARM64 system.

.PARAMETER Force
Run the tests outside GitHub Actions anyway.

.EXAMPLE
PS> .\Tests\EndToEnd\Invoke-EndToEndTest.ps1 -ModulePath .\Out\MyJavaManager\0.3.0\MyJavaManager.psd1

Run the end-to-end tests against the built module (in GitHub Actions).

#>

[CmdletBinding()]
param (
    [Parameter(Mandatory = $true)]
    [string] $ModulePath,

    [switch] $Arm64Only,

    [switch] $Force
)

$ErrorActionPreference = "Stop"

if (-not $Force -and $env:GITHUB_ACTIONS -ne "true") {
    throw "These tests download JDKs and change JAVA_HOME and the Path of the system. Run them in CI only (or use -Force)."
}

Import-Module -Name $ModulePath -Force

$DataDirectory = Join-Path -Path $HOME -ChildPath ".myjavamanager"
$PackagesDirectory = Join-Path -Path $DataDirectory -ChildPath "packages"
$OldPackagesDirectory = Join-Path -Path $HOME -ChildPath ".java_packages"  # Before 0.10.0
$InventoryFile = Join-Path -Path $DataDirectory -ChildPath "inventory.json"
$Failures = 0

#region Helpers
function Write-Step([string] $Title) {
    Write-Host "`n=== $Title" -ForegroundColor Cyan
}

function Assert-True([bool] $Condition, [string] $Message) {
    if ($Condition) {
        Write-Host "[PASS] $Message" -ForegroundColor Green
    }
    else {
        Write-Host "[FAIL] $Message" -ForegroundColor Red
        $script:Failures++
    }
}

function Assert-Throw([scriptblock] $ScriptBlock, [string] $ExpectedMessage, [string] $Message) {
    try {
        & $ScriptBlock
        Assert-True $false "$Message (no error)"
    }
    catch {
        Assert-True ($_.Exception.Message -like $ExpectedMessage) "$Message (error: $($_.Exception.Message))"
    }
}

function Get-InventoryEntry {
    # Read the inventory file directly, without the module
    if (-not (Test-Path -Path $InventoryFile)) {
        return
    }
    $Items = Get-Content -Path $InventoryFile -Raw | ConvertFrom-Json
    foreach ($Item in $Items) {
        if ($Item) { $Item }
    }
}

function Get-RegistryPathEntry([string] $Target) {
    # Raw value of the Path environment variable (without expanding %JAVA_HOME%)
    $Key = if ($Target -eq "Machine") {
        "HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Environment"
    }
    else {
        "HKCU:\Environment"
    }
    (Get-Item -Path $Key).GetValue("Path", "", "DoNotExpandEnvironmentNames") -split ";"
}

function Get-JavaVersionOutput {
    # java -version writes to stderr, which must not stop the script
    $ErrorActionPreference = "Continue"
    & java -version 2>&1 | Out-String
}
#endregion Helpers

Write-Step "Initial state"
Write-Host ("PowerShell {0} ({1})" -f $PSVersionTable.PSVersion, $PSVersionTable.PSEdition)
Write-Host ("System architecture: {0}" -f [System.Environment]::GetEnvironmentVariable("PROCESSOR_ARCHITECTURE", "Machine"))
Write-Host "JAVA_HOME (Process): $env:JAVA_HOME"
Assert-True (-not (Test-Path -Path $InventoryFile)) "No inventory file yet"

if ($Arm64Only) {
    Write-Step "Versions of Adoptium for ARM64"
    $Adoptium = & (Get-Module -Name MyJavaManager) { [JavaProvider]::new((Get-JavaProviderFile)["Adoptium"]) }
    foreach ($Version in $Adoptium.GetAvailableVersions()) {
        Assert-True ($null -ne $Adoptium.GetPackage($Version)) "Java $Version has an ARM64 package"
    }
    Assert-True ($Adoptium.GetAllPackages(21)[0].Link -like "*aarch64*") "The updates of Java 21 are ARM64 packages"

    Write-Step "Download Java 21 on ARM64"
    Install-Java -Version 21
    $Jdk21 = @(Get-InventoryEntry)[0]
    $Release = Get-Content -Path (Join-Path -Path $Jdk21.Path -ChildPath "release") -Raw
    Assert-True ($Release -match 'OS_ARCH="aarch64"') "Downloaded JDK is an ARM64 build"

    Switch-JavaVersion -Name $Jdk21.Name -Target Process
    Assert-True ((Get-JavaVersionOutput) -match 'version "21') "java -version runs Java 21"
}
else {
    Write-Step "Download Java 21"
    Install-Java -Version 21
    $Jdk21 = @(Get-InventoryEntry) | Where-Object -FilterScript { (Split-Path -Path $_.Path -Leaf) -like "jdk-21*" }
    Assert-True ($null -ne $Jdk21) "Java 21 entry added to the inventory"
    Assert-True ($Jdk21.Path -like "$PackagesDirectory\*") "Java 21 installed in .myjavamanager\packages ($($Jdk21.Path))"
    Assert-True (Test-Path -Path (Join-Path -Path $Jdk21.Path -ChildPath "bin\java.exe")) "Java 21 has bin\java.exe"
    $Release = Get-Content -Path (Join-Path -Path $Jdk21.Path -ChildPath "release") -Raw
    Assert-True ($Release -notmatch 'OS_ARCH="aarch64"') "Downloaded JDK is an x64 build"

    Write-Step "Download the default version"
    $Lts = (Invoke-RestMethod -Uri "https://api.adoptium.net/v3/info/available_releases").most_recent_lts
    $Console = (Get-Process -Id $PID).Path
    & $Console -NoProfile -NonInteractive -Command "Import-Module -Name '$ModulePath'; Install-Java"
    $JdkLts = @(Get-InventoryEntry) | Where-Object -FilterScript { (Split-Path -Path $_.Path -Leaf) -like "jdk-$Lts*" }
    Assert-True ($null -ne $JdkLts) "Latest LTS (Java $Lts) downloaded by default"

    Write-Step "Commands that need a menu, without a console"
    $Output = "" | & $Console -NoProfile -Command "Import-Module -Name '$ModulePath'; try { Switch-JavaVersion } catch { `$_.Exception.Message }" | Out-String
    Assert-True ($Output -like "*cannot show a menu*") "Switch-JavaVersion asks for the name ($Output)"

    Write-Step "Install-Java when the latest update is installed"
    $Output = Install-Java -Version 21 6>&1 | Out-String -Width 1000
    Assert-True ($Output -like "*already installed*$($Jdk21.Name)*") "Names the Java entry ($Output)"
    Assert-True (@(Get-InventoryEntry).Count -eq 2) "No other entry"

    Write-Step "-ErrorAction"
    Remove-JavaEntry -Name "missing" -ErrorAction SilentlyContinue -ErrorVariable MissingError
    Assert-True ("$MissingError" -like "*does not exist*") "The script goes on with SilentlyContinue, with the error in -ErrorVariable"
    Assert-Throw { Remove-JavaEntry -Name "missing" -ErrorAction Stop } "*does not exist*" "The error can be caught with Stop"
    $Output = & $Console -NoProfile -Command "Import-Module -Name '$ModulePath'; Remove-JavaEntry -Name missing 2>`$null; 'next command'" | Out-String
    Assert-True ($Output -like "*next command*") "The next command runs by default"

    Write-Step "Invalid Java version"
    foreach ($InvalidVersion in "21.0", 20.6, "21.0.2+13") {
        Assert-Throw { Install-Java -Version $InvalidVersion } "*is not valid*" "Refuses $InvalidVersion"
    }
    $CompletionLine = "Install-Java -Version 2"
    $Completions = (TabExpansion2 -inputScript $CompletionLine -cursorColumn $CompletionLine.Length).CompletionMatches.CompletionText
    Assert-True ($Completions -contains "21" -and $Completions -notcontains "17") "-Version completes the available versions ($($Completions -join ', '))"

    Write-Step "-Confirm"
    # Only one answer: another question would fail
    $Output = "y" | & $Console -NoProfile -Command "Import-Module -Name '$ModulePath'; Switch-JavaVersion -Name 21 -Target Process -Confirm; `$env:JAVA_HOME" | Out-String -Width 1000
    Assert-True ($Output -like "*is now in use*$($Jdk21.Path)*") "Asks once, then switches ($Output)"

    Write-Step "Several consoles at the same time"
    $Command = "Import-Module -Name '$ModulePath'; 1..20 | ForEach-Object { Add-JavaEntry -Path '$($Jdk21.Path)' -CustomName `"parallel-`$PID-`$_`"; Get-JavaEntry | Out-Null }"
    $Jobs = 1..5 | ForEach-Object -Process { Start-Job -ArgumentList $Console, $Command -ScriptBlock { & $args[0] -NoProfile -Command $args[1] 2>&1 | Out-String } }
    $Output = $Jobs | Receive-Job -Wait -AutoRemoveJob | Out-String
    $Count = @(Get-InventoryEntry | Where-Object -Property Name -Like "parallel-*").Count
    Assert-True ($Count -eq 100) "The 100 entries are in the inventory ($Count)"
    if ($Count -ne 100) { Write-Host $Output }
    Remove-JavaEntry -Name "parallel-*" 6>$null

    Write-Step "Get-JavaEntry"
    Assert-True (@(Get-JavaEntry).Count -eq 2) "Get-JavaEntry returns the 2 entries"

    Write-Step "Add-JavaEntry with a relative path"
    Push-Location -Path $PackagesDirectory
    try {
        Add-JavaEntry -Path (".\" + (Split-Path -Path $Jdk21.Path -Leaf)) -CustomName "relative-21"
    }
    finally {
        Pop-Location
    }
    $Relative = @(Get-InventoryEntry) | Where-Object -Property Name -EQ "relative-21"
    Assert-True ($Relative.Path -eq $Jdk21.Path) "Relative path resolved against the PowerShell location ($($Relative.Path))"

    Write-Step "Find-Java"
    $JdkDirectory = Join-Path -Path $env:ProgramFiles -ChildPath "Vendor"
    New-Item -Path $JdkDirectory -ItemType Directory | Out-Null
    foreach ($Name in "first", "second") { New-Item -Path (Join-Path -Path $JdkDirectory -ChildPath $Name) -ItemType Junction -Value $Jdk21.Path | Out-Null }
    $Found = @(Find-Java)
    Write-Host ($Found | Format-Table | Out-String -Width 200)
    Assert-True ($Found.Path -contains "$JdkDirectory\first" -and $Found.Path -notcontains $Jdk21.Path) "Finds the JDKs that are not in the inventory"
    Assert-True (@($Found.Name | Select-Object -Unique).Count -eq $Found.Count -and $Found.Name -notcontains $Jdk21.Name) "Gives them different names"
    Find-Java | Add-JavaEntry
    Assert-True (-not (Find-Java)) "All of them are added by Add-JavaEntry"
    $Found | Remove-JavaEntry
    foreach ($Name in "first", "second") { [System.IO.Directory]::Delete((Join-Path -Path $JdkDirectory -ChildPath $Name)) }
    Remove-Item -Path $JdkDirectory

    Write-Step "Old TLS versions by default"
    $Command = "[System.Net.ServicePointManager]::SecurityProtocol = 'Tls'; Import-Module -Name '$ModulePath'; Install-Java -Version 17 -WhatIf"
    $Output = & $Console -NoProfile -Command $Command 2>&1 | Out-String -Width 1000
    Assert-True ($Output -like "*What if*jdk-17*") "Java can be downloaded ($Output)"

    Write-Step "Tab completion of the Java entries"
    Add-JavaEntry -Path $Jdk21.Path -CustomName "my java"
    foreach ($Command in "Switch-JavaVersion", "Remove-JavaEntry") {
        $CompletionLine = "$Command -Name "
        $Completions = (TabExpansion2 -inputScript $CompletionLine -cursorColumn $CompletionLine.Length).CompletionMatches.CompletionText
        Assert-True ($Completions -contains $Jdk21.Name -and $Completions -contains "'my java'") "$Command completes -Name ($($Completions -join ', '))"
    }
    Remove-JavaEntry -Name "my java"

    Write-Step "Switch-JavaVersion -WhatIf"
    $PathBefore = $env:Path
    $JavaHomeBefore = $env:JAVA_HOME
    $UserJavaHomeBefore = [System.Environment]::GetEnvironmentVariable("JAVA_HOME", "User")
    $Output = & $Console -NoProfile -Command "Import-Module -Name '$ModulePath'; Switch-JavaVersion -Name 21 -WhatIf" | Out-String -Width 1000
    Assert-True ([regex]::Matches($Output, "What if:").Count -eq 1) "Shows the change only, without the internal steps ($Output)"
    Switch-JavaVersion -Name $Jdk21.Name -WhatIf
    Assert-True ($env:Path -eq $PathBefore) "Session Path unchanged"
    Assert-True ($env:JAVA_HOME -eq $JavaHomeBefore) "Session JAVA_HOME unchanged"
    Assert-True ([System.Environment]::GetEnvironmentVariable("JAVA_HOME", "User") -eq $UserJavaHomeBefore) "User JAVA_HOME unchanged"

    Write-Step "Switch-JavaVersion to Java 21 (User scope)"
    $env:Path = "C:\session-only-entry;" + $env:Path
    # A single entry in the User Path, as on a fresh Windows
    [Microsoft.Win32.Registry]::SetValue("HKEY_CURRENT_USER\Environment", "Path", "C:\only-user-entry", "ExpandString")
    Switch-JavaVersion -Name $Jdk21.Name
    $Entries = $env:Path -split ";"
    Assert-True ([System.Environment]::GetEnvironmentVariable("JAVA_HOME", "User") -eq $Jdk21.Path) "User JAVA_HOME set"
    Assert-True ((Get-RegistryPathEntry -Target User)[0] -eq "%JAVA_HOME%\bin") "%JAVA_HOME%\bin first in the User Path (registry)"
    Assert-True ((Get-RegistryPathEntry -Target User) -contains "C:\only-user-entry") "Single entry of the User Path kept"
    Assert-True ($env:JAVA_HOME -eq $Jdk21.Path) "Session JAVA_HOME set"
    Assert-True ($Entries[0] -eq "$($Jdk21.Path)\bin") "Java 21 bin first in the session Path"
    Assert-True ((Get-JavaEntry | Where-Object -Property InUse | Select-Object -ExpandProperty Path -Unique) -eq $Jdk21.Path) "Get-JavaEntry shows Java 21 in use"
    Assert-True ($Entries -contains "C:\session-only-entry") "Session-only Path entry kept"
    Assert-True ((Get-Command -Name java).Source -eq "$($Jdk21.Path)\bin\java.exe") "java resolves to Java 21"
    Assert-True ((Get-JavaVersionOutput) -match 'version "21') "java -version runs Java 21"

    Write-Step "Switch-JavaVersion to Java $Lts (User scope)"
    # Last in the User Path, as set by the versions before 0.6.0
    [Microsoft.Win32.Registry]::SetValue("HKEY_CURRENT_USER\Environment", "Path", "C:\only-user-entry;%JAVA_HOME%\bin", "ExpandString")
    Switch-JavaVersion -Name $JdkLts.Name
    $Entries = $env:Path -split ";"
    Assert-True ($Entries[0] -eq "$($JdkLts.Path)\bin") "Java $Lts bin first in the session Path"
    Assert-True ($Entries -notcontains "$($Jdk21.Path)\bin") "Java 21 bin removed from the session Path"
    Assert-True ($Entries -contains "C:\session-only-entry") "Session-only Path entry still kept"
    Assert-True ((Get-RegistryPathEntry -Target User)[0] -eq "%JAVA_HOME%\bin") "%JAVA_HOME%\bin moved first in the User Path"
    Assert-True (@(Get-RegistryPathEntry -Target User | Where-Object -FilterScript { $_ -eq "%JAVA_HOME%\bin" }).Count -eq 1) "%JAVA_HOME%\bin only once in the User Path"
    Assert-True ((Get-JavaVersionOutput) -match "version `"$Lts") "java -version runs Java $Lts"

    Write-Step "Switch-JavaVersion without a User Path"
    Remove-ItemProperty -Path "HKCU:\Environment" -Name "Path"
    Switch-JavaVersion -Name $JdkLts.Name
    Assert-True ((Get-RegistryPathEntry -Target User) -eq "%JAVA_HOME%\bin") "User Path created"

    Write-Step "Switch-JavaVersion to Java 21 (Process scope)"
    Switch-JavaVersion -Name 21 -Target Process
    Assert-True ($env:JAVA_HOME -eq $Jdk21.Path) "Session JAVA_HOME set to Java 21, from its version"
    Assert-True ([System.Environment]::GetEnvironmentVariable("JAVA_HOME", "User") -eq $JdkLts.Path) "User JAVA_HOME still Java $Lts"
    Assert-True ((Get-JavaVersionOutput) -match 'version "21') "java -version runs Java 21"

    Write-Step "Messages of the commands"
    # In another console: a redirection (6>&1) also gets the messages that are not shown
    $Command = "Import-Module -Name '$ModulePath'; Switch-JavaVersion -Name '$($Jdk21.Name)' -Target Process"
    $Messages = & $Console -NoProfile -Command $Command | Out-String
    Assert-True ($Messages -like "*is now in use*") "Messages shown by default"
    $Messages = & $Console -NoProfile -Command "$Command -InformationAction SilentlyContinue" | Out-String
    Assert-True ($LASTEXITCODE -eq 0 -and -not $Messages.Trim()) "-InformationAction SilentlyContinue hides the messages ($Messages)"

    Write-Step "Remove-JavaEntry -RemoveDirectory"
    Assert-Throw { Remove-JavaEntry -Name $Jdk21.Name -RemoveDirectory } "*is the current JAVA_HOME*" "Refuses to remove the current JAVA_HOME"
    Assert-True (Test-Path -Path $Jdk21.Path) "Java 21 directory kept"
    Get-JavaEntry | Where-Object -Property Name -EQ $JdkLts.Name | Switch-JavaVersion -Target Process
    Assert-True ($env:JAVA_HOME -eq $JdkLts.Path) "Switch-JavaVersion accepts a Java entry from the pipeline"
    Remove-JavaEntry -Name "relative-21" -RemoveDirectory
    Assert-True (Test-Path -Path $Jdk21.Path) "Directory shared with another entry kept"
    Assert-True (-not (@(Get-InventoryEntry) | Where-Object -Property Name -EQ "relative-21")) "Entry with shared directory removed"
    $OpenFile = [System.IO.File]::OpenRead("$($Jdk21.Path)\bin\java.exe")
    $FileCount = @(Get-ChildItem -Path $Jdk21.Path -Recurse).Count
    Assert-Throw { Remove-JavaEntry -Name $Jdk21.Name -RemoveDirectory } "*is kept*" "Refuses to remove a directory with a file in use"
    $OpenFile.Close()
    Assert-True (@(Get-ChildItem -Path $Jdk21.Path -Recurse).Count -eq $FileCount) "Java 21 directory still complete"
    Remove-JavaEntry -Name $Jdk21.Name -RemoveDirectory
    Assert-True (-not (Test-Path -Path $Jdk21.Path)) "Java 21 directory removed"
    Assert-True (-not (@(Get-InventoryEntry) | Where-Object -Property Name -EQ $Jdk21.Name)) "Java 21 entry removed"

    Write-Step "Remove the last Java entry"
    Remove-JavaEntry -Name $JdkLts.Name
    Assert-True (@(Get-InventoryEntry).Count -eq 0) "Inventory is empty"
    Assert-True ((Get-Content -Path $InventoryFile -Raw) -notmatch "null") "Inventory file has no null item"
    Assert-True (@(Get-JavaEntry).Count -eq 0) "Get-JavaEntry returns nothing when the inventory is empty"
    Assert-Throw { Switch-JavaVersion -Name "any" } "*no Java entry*" "Switch-JavaVersion reports the empty inventory"
    Add-JavaEntry -Path $JdkLts.Path -CustomName "lts-again"
    Assert-True (@(Get-InventoryEntry).Count -eq 1) "A Java entry can be added again"

    Write-Step "Switch-JavaVersion in the Machine scope without the rights"
    # Same error as without administrator rights: the registry key cannot be opened for writing
    # Not Set-Acl: it also needs the right that is denied, so it cannot restore it
    $MachineKey = [Microsoft.Win32.Registry]::LocalMachine.OpenSubKey("SYSTEM\CurrentControlSet\Control\Session Manager\Environment", "ReadWriteSubTree", "ReadPermissions, ChangePermissions")
    $Acl = $MachineKey.GetAccessControl("Access")
    $Rule = New-Object -TypeName System.Security.AccessControl.RegistryAccessRule -ArgumentList ([System.Security.Principal.WindowsIdentity]::GetCurrent().User), "SetValue", "Deny"
    $Acl.AddAccessRule($Rule)
    $MachineKey.SetAccessControl($Acl)
    $JavaHomeBefore = $env:JAVA_HOME
    Assert-Throw { Switch-JavaVersion -Name "lts-again" -Target Machine } "*Run PowerShell as administrator*" "Tells to run PowerShell as administrator"
    Assert-True ($env:JAVA_HOME -eq $JavaHomeBefore) "Session JAVA_HOME not changed"
    $Acl.RemoveAccessRule($Rule) | Out-Null
    $MachineKey.SetAccessControl($Acl)
    $MachineKey.Close()

    Write-Step "Switch-JavaVersion to Java $Lts (Machine scope)"
    $Warnings = Switch-JavaVersion -Name "lts-again" -Target Machine 3>&1 6>$null | Out-String -Width 1000
    Assert-True ($Warnings -like "*other users*") "Warning for a Java in the folder of the user ($Warnings)"
    Assert-True ([System.Environment]::GetEnvironmentVariable("JAVA_HOME", "Machine") -eq $JdkLts.Path) "Machine JAVA_HOME set"
    Assert-True ((Get-RegistryPathEntry -Target Machine)[0] -eq "%JAVA_HOME%\bin") "%JAVA_HOME%\bin first in the Machine Path (registry)"
    Assert-True (-not (Test-Path -Path "HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Environment\Path")) "No Path subkey created under the Environment key"

    Write-Step "Providers"
    # User providers: the examples of docs/providers.md
    $UserProviders = Join-Path -Path $DataDirectory -ChildPath "providers"
    New-Item -Path $UserProviders -ItemType Directory -Force | Out-Null
    $ProviderPage = Get-Content -Path (Join-Path -Path $PSScriptRoot -ChildPath "..\..\docs\providers.md") -Raw
    foreach ($Example in [regex]::Matches($ProviderPage, '<code>(\w+\.json)</code>[^`]+```json([^`]+)```')) {
        Set-Content -Path (Join-Path -Path $UserProviders -ChildPath $Example.Groups[1].Value) -Value $Example.Groups[2].Value
    }
    $CompletionLine = "Install-Java -Provider "
    $Completions = (TabExpansion2 -inputScript $CompletionLine -cursorColumn $CompletionLine.Length).CompletionMatches.CompletionText -join ", "
    Assert-True ($Completions -eq "Adoptium, Corretto, Microsoft, Zulu") "-Provider completes the built-in and user providers ($Completions)"
    Assert-Throw { Install-Java -Version 21 -Provider "DoesNotExist" } "*provider `"DoesNotExist`" not found*" "Unknown provider refused"

    # Vendor written in the "release" file of the JDK of each provider
    $Implementors = [ordered] @{
        Zulu      = "Azul Systems, Inc."
        Corretto  = "Amazon.com Inc."
        Microsoft = "Microsoft"
    }
    foreach ($ProviderName in $Implementors.Keys) {
        Write-Step "Download Java 17 from $ProviderName"
        Install-Java -Version 17 -Provider $ProviderName
        $Jdk17 = @(Get-InventoryEntry) | Where-Object -Property Name -Like "$ProviderName-jdk-17*"
        Assert-True ($null -ne $Jdk17) "Java 17 entry named after the provider ($($Jdk17.Name))"
        Assert-True ($Jdk17.Path -like "$PackagesDirectory\$ProviderName\*") "Java 17 installed in the directory of the provider ($($Jdk17.Path))"
        $Release = Get-Content -Path (Join-Path -Path $Jdk17.Path -ChildPath "release") -Raw
        Assert-True ($Release -match 'JAVA_VERSION="17') "Downloaded JDK is Java 17"
        Assert-True ($Release -match "IMPLEMENTOR=`"$([regex]::Escape($Implementors[$ProviderName]))`"") "Downloaded JDK is built by $($Implementors[$ProviderName])"
    }

    Write-Step "Automatic switch in a project"
    $Project = Join-Path -Path $env:TEMP -ChildPath "myjava_project"
    New-Item -Path (Join-Path -Path $Project -ChildPath "src") -ItemType Directory -Force | Out-Null
    Set-Content -Path (Join-Path -Path $Project -ChildPath ".myjavarc") -Value 17
    $JavaHomeBefore = $env:JAVA_HOME
    function global:prompt { $script:LastStatus = $?; "PS> " }
    Enable-JavaAutoSwitch
    Push-Location -Path (Join-Path -Path $Project -ChildPath "src")
    Assert-True ((prompt) -eq "PS> ") "Original prompt kept"
    Assert-True ((Get-JavaVersionOutput) -match 'version "17') "java -version runs Java 17 in the project"
    Pop-Location
    Get-Item -Path "missing" -ErrorAction SilentlyContinue
    prompt | Out-Null
    Assert-True (-not $script:LastStatus) "Original prompt gets the status of the last command"
    Assert-True ($env:JAVA_HOME -eq $JavaHomeBefore) "Previous JAVA_HOME back outside the project"

    Write-Step "Command name before 0.7.0"
    Assert-True ((Get-Alias -Name Invoke-DownloadJavaPackage).Definition -eq "Install-Java") "Invoke-DownloadJavaPackage is an alias of Install-Java"

    Write-Step "Warning when the Java of the Machine Path is used before the one of the User Path"
    $Warnings = Switch-JavaVersion -Name "lts-again" 3>&1 6>$null | Out-String -Width 1000
    Assert-True (-not $Warnings) "No warning for the Java of the Machine Path itself ($Warnings)"
    $Warnings = Switch-JavaVersion -Name $Jdk17.Name 3>&1 6>$null | Out-String -Width 1000
    Assert-True ($Warnings -like "*$($JdkLts.Path)\bin*machine Path*") "Warning names the Java of the Machine Path ($Warnings)"

    Write-Step "Warning when the JAVA_HOME of the user replaces the one of the machine"
    $Warnings = Switch-JavaVersion -Name "lts-again" -Target Machine 3>&1 6>$null | Out-String -Width 1000
    Assert-True ($Warnings -like "*$($Jdk17.Path)*JAVA_HOME of your user*") "Warning names the JAVA_HOME of the user ($Warnings)"

    Write-Step "Install an exact version"
    Assert-Throw { Install-Java -Version 21.0.99 } "*21.0.99 is not available*21.0.2,*" "Names the available updates"
    Assert-Throw { Install-Java -Version 17.0.4 -Provider Microsoft } "*no list of updates*" "Refused for a provider without a list of updates"
    $CompletionLine = "Install-Java -Version 21.0."
    $Completions = (TabExpansion2 -inputScript $CompletionLine -cursorColumn $CompletionLine.Length).CompletionMatches.CompletionText
    Assert-True ($Completions -contains "21.0.2" -and $Completions -notcontains "21") "-Version completes the updates ($($Completions -join ', '))"
    # 17.0.4.1 and the latest updates also exist. java.exe of Zulu 11.0.8 has the version 11.41.0.23, and the directory of Adoptium 17.0.9 is not the name of its release
    foreach ($Exact in @{ Version = "21.0.2"; Output = 'version "21.0.2"'; Provider = "Adoptium" }, @{ Version = "8.0.392"; Output = 'version "1.8.0_392"'; Provider = "Adoptium" }, @{ Version = "17.0.4"; Output = 'version "17.0.4"'; Provider = "Zulu" },
        @{ Version = "11.0.8"; Output = 'version "11.0.8"'; Provider = "Zulu" }, @{ Version = "17.0.9"; Output = 'version "17.0.9"'; Provider = "Adoptium" }) {
        $Output = Install-Java -Version $Exact.Version -Provider $Exact.Provider 6>&1 | Out-String -Width 1000
        Assert-True ($Output -like "*Update-Java will not change it. The latest update, *") "Tells that it is not the latest update ($Output)"
        Switch-JavaVersion -Name $Exact.Version -Target Process
        Assert-True ((Get-JavaVersionOutput) -match [regex]::Escape($Exact.Output)) "java -version runs Java $($Exact.Version)"
        Assert-True ((Get-JavaEntry | Where-Object -Property InUse).Name -like "*jdk-$($Exact.Version)-exact") "Java entry with an exact version ($((Get-JavaEntry | Where-Object -Property InUse).Name))"
        Assert-True ($env:JAVA_HOME -like "$DataDirectory\exact\*") "Installed apart from the other packages ($env:JAVA_HOME)"
        $Output = Install-Java -Version $Exact.Version -Provider $Exact.Provider 6>&1 | Out-String -Width 1000
        Assert-True ($Output -like "Java $($Exact.Version) is already installed*") "Not downloaded again ($Output)"
    }
    Install-Java -Version 11
    Switch-JavaVersion -Name 11 -Target Process
    Assert-True ($env:JAVA_HOME -like "$PackagesDirectory\*") "Java 11 is the latest update, not 11.0.8 ($env:JAVA_HOME)"
    Switch-JavaVersion -Name 21.0.2 -Target Process
    $Exact21 = $env:JAVA_HOME
    Remove-JavaEntry -Name "Zulu-jdk-*-exact", "jdk-8*-exact", "jdk-17*-exact", "jdk-11*" -RemoveDirectory

    Write-Step "Update-Java -RemoveOld"
    # Make the latest update look like an old one, installed before 0.10.0: same Java, in another directory
    $OldPath = Join-Path -Path $OldPackagesDirectory -ChildPath "jdk-old"
    Remove-JavaEntry -Name "lts-again"
    New-Item -Path $OldPackagesDirectory -ItemType Directory -Force | Out-Null
    Move-Item -Path $JdkLts.Path -Destination $OldPath
    Add-JavaEntry -Path $OldPath -CustomName "old"
    [System.Environment]::SetEnvironmentVariable("JAVA_HOME", $null, "Machine")
    Switch-JavaVersion -Name "old"
    Update-Java -RemoveOld
    Assert-True (Test-Path -Path (Join-Path -Path $JdkLts.Path -ChildPath "bin\java.exe")) "Latest update of Java $Lts installed"
    Assert-True ([System.Environment]::GetEnvironmentVariable("JAVA_HOME", "User") -eq $JdkLts.Path) "User JAVA_HOME set to the latest update"
    Assert-True (-not (Test-Path -Path $OldPath)) "Directory of the old update removed"
    Assert-True (-not (@(Get-InventoryEntry) | Where-Object -Property Name -EQ "old")) "Entry of the old update removed"
    Assert-True (@(Get-InventoryEntry | Where-Object -Property Name -Like "*-jdk-17*").Count -eq 3) "Java 17 of the other providers kept"
    Assert-True ((Test-Path -Path "$Exact21\bin\java.exe") -and @(Get-InventoryEntry | Where-Object -Property Path -EQ $Exact21).Count -eq 1) "Java 21.0.2 kept"
    Assert-True (@(Get-InventoryEntry | Where-Object -Property Name -Like "jdk-21*").Count -eq 1) "No other Java 21 installed"
    Remove-JavaEntry -Name "jdk-21.0.2-exact" -RemoveDirectory
    Assert-True (-not (Test-Path -Path $Exact21)) "Java 21.0.2 removed"

    Write-Step "Package installed before 0.10.0"
    Move-Item -Path $JdkLts.Path -Destination $OldPackagesDirectory
    Assert-Throw { Install-Java -Version $Lts } "*already exists*" "Package of .java_packages not downloaded again"
    Move-Item -Path (Join-Path -Path $OldPackagesDirectory -ChildPath (Split-Path -Path $JdkLts.Path -Leaf)) -Destination $JdkLts.Path
    Assert-True (-not (Test-Path -Path "$DataDirectory\temp")) "No temporary directory left"

    Write-Step "Java home directory with brackets in its name"
    $BracketsPath = Join-Path -Path $env:TEMP -ChildPath "jdk[1]"
    Copy-Item -Path $JdkLts.Path -Destination $BracketsPath -Recurse
    Add-JavaEntry -Path $BracketsPath -CustomName "brackets"
    Remove-JavaEntry -Name "brackets" -RemoveDirectory
    Assert-True (-not (Test-Path -LiteralPath $BracketsPath)) "Directory with brackets in its name removed"

    Write-Step "Remove several Java entries"
    Get-JavaEntry | Where-Object -Property Name -Like "*-jdk-17*" | Remove-JavaEntry -RemoveDirectory
    Assert-True (@(Get-InventoryEntry).Count -eq 1) "The three entries of Java 17 removed, the other one kept"
    Assert-True (-not (Get-ChildItem -Path "$PackagesDirectory\Zulu", "$PackagesDirectory\Corretto", "$PackagesDirectory\Microsoft")) "Their directories removed"

    Write-Step "Files of the previous versions"
    $Name = (Get-JavaEntry).Name
    $ModuleFile = (Get-Module -Name MyJavaManager).Path
    foreach ($OldInventoryFile in "$HOME\MyJavaManager.json", "$OldPackagesDirectory\inventory.json") {
        Move-Item -Path $InventoryFile -Destination $OldInventoryFile
        Import-Module -Name $ModuleFile -Force
        Assert-True ((Get-JavaEntry).Name -eq $Name) "Java entry kept after the move of $OldInventoryFile"
        Assert-True (-not (Test-Path -Path $OldInventoryFile)) "$OldInventoryFile moved"
        Set-Content -Path $OldInventoryFile -Value "[]"
        Import-Module -Name $ModuleFile -Force
        Assert-True ((Get-JavaEntry).Name -eq $Name) "Current inventory file never replaced by $OldInventoryFile"
        Remove-Item -Path $OldInventoryFile
    }
    Move-Item -Path $UserProviders -Destination $OldPackagesDirectory
    Import-Module -Name $ModuleFile -Force
    Assert-True (Test-Path -Path (Join-Path -Path $UserProviders -ChildPath "Microsoft.json")) "User providers moved"
}

Write-Host ""
if ($Failures -gt 0) {
    Write-Host "$Failures check(s) failed." -ForegroundColor Red
    exit 1
}
Write-Host "All checks passed." -ForegroundColor Green
