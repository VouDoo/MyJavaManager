#Requires -Modules @{ ModuleName = "Pester"; ModuleVersion = "5.0.0" }

BeforeAll {
    # Load the classes and the functions directly from the sources
    $SourceDirectory = Join-Path -Path $PSScriptRoot -ChildPath "../Source"
    . (Join-Path -Path $SourceDirectory -ChildPath "Classes/00_PathFormat.ps1")
    foreach ($File in "Private/Interactive/Write-CommandError", "Private/Java/Get-JavaVersion", "Private/Java/Test-JavaHomeDirectory", "Public/Get-JavaEntry", "Public/Find-Java") {
        . (Join-Path -Path $SourceDirectory -ChildPath "$File.ps1")
    }

    function New-TestJava([string] $Directory, [string[]] $Program = @("java", "javac")) {
        $Path = Join-Path -Path $TestDrive -ChildPath $Directory
        New-Item -Path (Join-Path -Path $Path -ChildPath "bin") -ItemType Directory -Force | Out-Null
        $Program | ForEach-Object -Process { Set-Content -Path (Join-Path -Path $Path -ChildPath "bin/$_.exe") -Value "" }
        (Get-Item -Path $Path).FullName
    }
}

Describe "Find-Java" {

    BeforeEach {
        $SavedValues = $env:ProgramFiles, $env:JAVA_HOME
        $env:ProgramFiles = $TestDrive
        $env:JAVA_HOME = $null
        Mock -CommandName Get-JavaVersion -MockWith { "jdk-21.0.9.0" }
        Mock -CommandName Get-JavaEntry -MockWith { [pscustomobject]@{ Name = "known"; Path = Join-Path -Path $TestDrive -ChildPath "Vendor" | Join-Path -ChildPath "known" } }
    }

    AfterEach {
        $env:ProgramFiles, $env:JAVA_HOME = $SavedValues
    }

    It "Finds only the JDKs that are not in the inventory, with different names" {
        New-TestJava -Directory "Vendor/known" | Out-Null
        New-TestJava -Directory "Vendor/jre" -Program "java" | Out-Null
        New-TestJava -Directory "Program/internal/jdk" | Out-Null
        $Expected = (New-TestJava -Directory "Vendor/one"), (New-TestJava -Directory "Vendor/two")

        $Found = Find-Java | Where-Object -Property Path -Like "$TestDrive*"
        $Found.Path | Should -Be $Expected
        # The first one also has a suffix when the computer has other JDKs
        $Found.Name[0] | Should -BeLike "jdk-21.0.9.0*"
        $Found.Name[1] | Should -Be "jdk-21.0.9.0-two"
    }
}
