#Requires -Modules @{ ModuleName = "Pester"; ModuleVersion = "5.0.0" }

BeforeAll {
    # Load the classes and the functions directly from the sources
    $SourceDirectory = Join-Path -Path $PSScriptRoot -ChildPath "../Source"
    Get-ChildItem -Path (Join-Path -Path $SourceDirectory -ChildPath "Classes") -Filter "*.ps1" | Sort-Object -Property Name | ForEach-Object -Process {
        . $_.FullName
    }
    foreach ($File in "Interactive/Test-InteractiveConsole", "Interactive/Write-CommandError", "Java/Find-JavaEntry", "Java/Get-JavaUpdate", "Java/Get-JavaVersion", "Java/Select-JavaEntry", "Java/Set-EnvJavaHome", "Java/Test-JavaHomeDirectory") {
        . (Join-Path -Path $SourceDirectory -ChildPath "Private/$File.ps1")
    }
    . (Join-Path -Path $SourceDirectory -ChildPath "Public/Switch-JavaVersion.ps1")
}

Describe "Switch-JavaVersion" {

    BeforeAll {
        $Inventory = [Inventory]::new()
        $Inventory.Path = Join-Path -Path $TestDrive -ChildPath "inventory.json"
        foreach ($Version in "jdk-21.0.9.1", "jdk-21.0.13.1", "jdk-17.0.1.0") {
            $Inventory.AddJavaEntry($Version, (Join-Path -Path $TestDrive -ChildPath $Version))
        }
        $Inventory.SaveFile()

        Mock -CommandName New-Object -MockWith { [InventoryEntry]::new($ArgumentList[0], $ArgumentList[1]) }
        Mock -CommandName New-Object -ParameterFilter { $TypeName -eq "Inventory" } -MockWith { $Inventory }
        Mock -CommandName Test-JavaHomeDirectory -MockWith { $true }
        Mock -CommandName Get-JavaVersion -MockWith { Split-Path -Path $Path -Leaf }
        Mock -CommandName Set-EnvJavaHome
    }

    It "Uses <Expected> with the name <Name>" -TestCases @(
        @{ Name = "jdk-21.0.9.1"; Expected = "jdk-21.0.9.1" }
        @{ Name = "21"; Expected = "jdk-21.0.13.1" }
    ) {
        Switch-JavaVersion -Name $Name 6>$null
        Should -Invoke -CommandName Set-EnvJavaHome -Times 1 -Exactly -ParameterFilter { (Split-Path -Path $Path -Leaf) -eq $Expected }
    }

    It "Fails with a Java version that is not in the inventory" {
        { Switch-JavaVersion -Name "8" } | Should -Throw "*`"8`" does not exist*"
        Should -Invoke -CommandName Set-EnvJavaHome -Times 0 -Exactly
    }

    It "Asks for the name when the console cannot show a menu" {
        Mock -CommandName Test-InteractiveConsole -MockWith { $false }
        { Switch-JavaVersion } | Should -Throw "*cannot show a menu*-Name*"
    }
}
