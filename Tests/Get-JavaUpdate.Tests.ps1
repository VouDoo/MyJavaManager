#Requires -Modules @{ ModuleName = "Pester"; ModuleVersion = "5.0.0" }

BeforeAll {
    # Load the functions directly from the sources
    foreach ($Function in "Get-JavaUpdate", "Get-JavaVersion") {
        . (Join-Path -Path $PSScriptRoot -ChildPath "../Source/Private/Java/$Function.ps1")
    }
}

Describe "Get-JavaUpdate" {

    It "Reads <Expected> from <Release> in the release file" -TestCases @(
        @{ Release = "21.0.13.1"; Expected = "21.0.13.1" }
        @{ Release = "21.0.2"; Expected = "21.0.2.0" }
        @{ Release = "21.0.13.0.3"; Expected = "21.0.13.0" }
        @{ Release = "21"; Expected = "21.0.0.0" }
        @{ Release = "1.8.0_392"; Expected = "8.0.392.0" }
    ) {
        # Version of java.exe in some packages of Azul Zulu
        Mock -CommandName Get-JavaVersion -MockWith { "jdk-11.41.0.23" }
        Set-Content -Path (Join-Path -Path $TestDrive -ChildPath "release") -Value 'IMPLEMENTOR="Vendor"', "JAVA_VERSION=`"$Release`"", 'JAVA_VERSION_DATE="2024-01-16"'
        Get-JavaUpdate -Path $TestDrive | Should -Be ([version] $Expected)
    }

    It "Reads <Expected> from java.exe (<JavaVersion>) without a release file" -TestCases @(
        @{ JavaVersion = "jdk-21.0.13.1"; Expected = "21.0.13.1" }
        @{ JavaVersion = "jre-8.0.3920.8"; Expected = "8.0.392.0" }
    ) {
        Mock -CommandName Get-JavaVersion -MockWith { $JavaVersion }
        Get-JavaUpdate -Path (Join-Path -Path $TestDrive -ChildPath "missing") | Should -Be ([version] $Expected)
    }
}
