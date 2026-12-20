#Requires -Modules @{ ModuleName = "Pester"; ModuleVersion = "5.0.0" }

BeforeAll {
    # Load the classes and the functions directly from the sources
    $SourceDirectory = Join-Path -Path $PSScriptRoot -ChildPath "../Source"
    Get-ChildItem -Path (Join-Path -Path $SourceDirectory -ChildPath "Classes") -Filter "*.ps1" | Sort-Object -Property Name | ForEach-Object -Process {
        . $_.FullName
    }
    foreach ($Function in "Find-JavaEntry", "Get-JavaUpdate", "Get-JavaVersion", "Test-JavaHomeDirectory") {
        . (Join-Path -Path $SourceDirectory -ChildPath "Private/Java/$Function.ps1")
    }
}

Describe "Find-JavaEntry" {

    BeforeAll {
        $Inventory = [Inventory]::new()
        $Inventory.Path = Join-Path -Path $TestDrive -ChildPath "inventory.json"
        foreach ($Version in "jdk-21.0.2.0", "jdk-21.0.9.1", "jdk-21.0.13.1", "jdk-8.0.4820.8") {
            $Inventory.AddJavaEntry("entry $Version", (Join-Path -Path $TestDrive -ChildPath $Version))
        }
        # Same update from another vendor
        $Inventory.AddJavaEntry("other jdk-21.0.13.1", (Join-Path -Path $TestDrive -ChildPath "other" | Join-Path -ChildPath "jdk-21.0.13.1"))
        $Inventory.SaveFile()

        Mock -CommandName New-Object -MockWith { [InventoryEntry]::new($ArgumentList[0], $ArgumentList[1]) }
        Mock -CommandName New-Object -ParameterFilter { $TypeName -eq "Inventory" } -MockWith { $Inventory }
        Mock -CommandName Test-JavaHomeDirectory -MockWith { $true }
        Mock -CommandName Get-JavaVersion -MockWith { Split-Path -Path $Path -Leaf }
    }

    It "Finds <Expected> from <Version>" -TestCases @(
        @{ Version = "entry jdk-21.0.9.1"; Expected = "entry jdk-21.0.9.1" }
        @{ Version = "21"; Expected = "entry jdk-21.0.13.1" }
        @{ Version = "8"; Expected = "entry jdk-8.0.4820.8" }
        @{ Version = "21.0.9.1"; Expected = "entry jdk-21.0.9.1" }
        @{ Version = "21.0.2"; Expected = "entry jdk-21.0.2.0" }
        @{ Version = "21.0.2.0"; Expected = "entry jdk-21.0.2.0" }
        @{ Version = "8.0.482"; Expected = "entry jdk-8.0.4820.8" }
    ) {
        (Find-JavaEntry -Version $Version).Name | Should -Be $Expected
    }

    It "With the same update twice, prefers the exact one for <Version> only if it is an exact version" -TestCases @(
        @{ Version = "17"; Expected = "normal" }
        @{ Version = "17.0.4"; Expected = "exact" }
    ) {
        $Both = [Inventory]::new()
        $Both.Path = Join-Path -Path $TestDrive -ChildPath "both.json"
        $Exact = "$TestDrive\.myjavamanager\exact\jdk-17.0.4.0"
        $Normal = Join-Path -Path $TestDrive -ChildPath "jdk-17.0.4.0"
        Mock -CommandName Get-JavaVersion -MockWith { "jdk-17.0.4.0" }
        Mock -CommandName New-Object -ParameterFilter { $TypeName -eq "Inventory" } -MockWith { $Both }
        foreach ($Names in @("exact", "normal"), @("normal", "exact")) {
            $Both.JavaEntries = @()
            foreach ($Name in $Names) { $Both.AddJavaEntry($Name, $(if ($Name -eq "exact") { $Exact } else { $Normal })) }
            $Both.SaveFile()
            (Find-JavaEntry -Version $Version).Name | Should -Be $Expected
        }
    }

    It "Returns nothing for a version that is not in the inventory (<_>)" -ForEach "2", "21.0.9", "21.0.13", "8.0.48" {
        Find-JavaEntry -Version $_ | Should -BeNullOrEmpty
    }
}
