#Requires -Modules @{ ModuleName = "Pester"; ModuleVersion = "5.0.0" }

BeforeAll {
    # Load the functions directly from the sources
    $PrivateDirectory = Join-Path -Path $PSScriptRoot -ChildPath "../Source/Private"
    . (Join-Path -Path $PrivateDirectory -ChildPath "Environment/Import-BatchPathsFromEnvPath.ps1")
    . (Join-Path -Path $PrivateDirectory -ChildPath "Java/Get-MachineJavaPath.ps1")

    $Empty = Join-Path -Path $TestDrive -ChildPath "empty"
    $First = Join-Path -Path $TestDrive -ChildPath "first"
    $Second = Join-Path -Path $TestDrive -ChildPath "second"
    New-Item -Path $Empty, $First, $Second -ItemType Directory | Out-Null
    New-Item -Path (Join-Path -Path $First -ChildPath "java.exe"), (Join-Path -Path $Second -ChildPath "java.exe") -ItemType File | Out-Null
}

Describe "Get-MachineJavaPath" {

    It "Returns the first directory that contains java.exe" {
        Mock -CommandName Import-BatchPathsFromEnvPath -MockWith { $Empty, $First, $Second }
        Get-MachineJavaPath | Should -Be $First
    }

    It "Expands the environment variables" {
        $env:MyJavaManagerTest = $Second
        try {
            Mock -CommandName Import-BatchPathsFromEnvPath -MockWith { "%MyJavaManagerTest%" }
            Get-MachineJavaPath | Should -Be $Second
        }
        finally {
            $env:MyJavaManagerTest = $null
        }
    }

    It "Returns nothing when there is no Java, even with invalid directories" {
        Mock -CommandName Import-BatchPathsFromEnvPath -MockWith { $Empty, "Z:\missing", '"C:\quoted"' }
        Get-MachineJavaPath | Should -BeNullOrEmpty
    }
}
