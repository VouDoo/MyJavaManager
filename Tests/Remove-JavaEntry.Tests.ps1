#Requires -Modules @{ ModuleName = "Pester"; ModuleVersion = "5.0.0" }

BeforeAll {
    # Load the classes and the functions directly from the sources
    $SourceDirectory = Join-Path -Path $PSScriptRoot -ChildPath "../Source"
    Get-ChildItem -Path (Join-Path -Path $SourceDirectory -ChildPath "Classes") -Filter "*.ps1" | Sort-Object -Property Name | ForEach-Object -Process {
        . $_.FullName
    }
    foreach ($File in "Private/Interactive/Write-CommandError", "Private/Java/Test-JavaHomeDirectory", "Private/Java/Get-JavaHomeRemovalStatus", "Private/Java/Select-JavaEntry", "Public/Remove-JavaEntry") {
        . (Join-Path -Path $SourceDirectory -ChildPath "$File.ps1")
    }

    function Get-TestInventory {
        # Inventory whose file lives in the Pester test drive instead of $HOME
        $Inventory = [Inventory]::new()
        $Inventory.Path = Join-Path -Path $TestDrive -ChildPath "MyJavaManager.json"
        $Inventory.ReadFile()
        $Inventory
    }

    function Add-TestEntry([string] $Name, [string] $Directory = $Name) {
        $JavaHome = Join-Path -Path $TestDrive -ChildPath $Directory
        [System.IO.Directory]::CreateDirectory("$JavaHome/bin") | Out-Null
        [System.IO.File]::WriteAllText("$JavaHome/bin/java.exe", "")
        $Inventory = Get-TestInventory
        $Inventory.AddJavaEntry($Name, $JavaHome)
        $Inventory.SaveFile()
        [pscustomobject]@{ Name = $Name; Path = $JavaHome }
    }
}

Describe "Remove-JavaEntry" {

    BeforeEach {
        $SavedJavaHome = $env:JAVA_HOME
        $env:JAVA_HOME = $null
        Get-ChildItem -Path $TestDrive | Remove-Item -Recurse -Force
        Mock -CommandName New-Object -MockWith {
            if ($TypeName -eq "InventoryEntry") { return [InventoryEntry]::new($ArgumentList[0], $ArgumentList[1]) }
            $Inventory = [Inventory]::new()
            $Inventory.Path = Join-Path -Path $TestDrive -ChildPath "MyJavaManager.json"
            $Inventory
        }
        Mock -CommandName Write-Warning
    }

    AfterEach {
        $env:JAVA_HOME = $SavedJavaHome
    }

    It "Keeps the entry in use, removes the next ones, and names the entry kept" {
        $Entries = (Add-TestEntry -Name "used"), (Add-TestEntry -Name "other")
        $env:JAVA_HOME = $Entries[0].Path
        { $Entries | Remove-JavaEntry -RemoveDirectory 6>$null } | Should -Throw "*`"used`" is kept*current JAVA_HOME*"
        (Get-TestInventory).JavaEntries.Name | Should -Be "used"
        Test-Path -Path $Entries[0].Path | Should -BeTrue
        Test-Path -Path $Entries[1].Path | Should -BeFalse
    }

    It "Previews with -WhatIf the removal of a directory shared by the entries to remove" {
        $Entries = (Add-TestEntry -Name "first" -Directory "shared"), (Add-TestEntry -Name "second" -Directory "shared")
        $Entries | Remove-JavaEntry -RemoveDirectory -WhatIf
        Should -Invoke -CommandName Write-Warning -Times 1 -Exactly
        (Get-TestInventory).JavaEntries.Count | Should -Be 2

        $Entries | Remove-JavaEntry -RemoveDirectory 6>$null
        Should -Invoke -CommandName Write-Warning -Times 2 -Exactly
        Test-Path -Path $Entries[0].Path | Should -BeFalse
    }

    It "Keeps the whole directory and the entry when a file is in use" {
        $Entry = Add-TestEntry -Name "locked"
        Mock -CommandName Rename-Item -MockWith { throw "in use" }
        { $Entry | Remove-JavaEntry -RemoveDirectory } | Should -Throw "*`"locked`" is kept*"
        Test-Path -Path (Join-Path -Path $Entry.Path -ChildPath "bin/java.exe") | Should -BeTrue
        (Get-TestInventory).JavaEntries.Name | Should -Be "locked"
    }

    It "Removes only the directory of the entry when its name has brackets" {
        $Entries = (Add-TestEntry -Name "jdk1"), (Add-TestEntry -Name "jdk[1]")
        $Entries[1] | Remove-JavaEntry -RemoveDirectory 6>$null
        Test-Path -LiteralPath $Entries[0].Path | Should -BeTrue
        Test-Path -LiteralPath $Entries[1].Path | Should -BeFalse
    }

    It "Removes the entries that match a wildcard, or several names" {
        "zulu-17", "zulu-21", "jdk-8", "jdk-11", "jdk-17" | ForEach-Object -Process { Add-TestEntry -Name $_ } | Out-Null
        Remove-JavaEntry -Name "zulu*" 6>$null
        Remove-JavaEntry -Name "jdk-8", "jdk-11" 6>$null
        (Get-TestInventory).JavaEntries.Name | Should -Be "jdk-17"
        { Remove-JavaEntry -Name "zulu*" } | Should -Throw "*`"zulu*`" does not exist*"
    }
}
