#Requires -Modules @{ ModuleName = "Pester"; ModuleVersion = "5.0.0" }

BeforeAll {
    . (Join-Path -Path $PSScriptRoot -ChildPath "../Source/Private/Java/Test-NewerJavaPackage.ps1")
}

Describe "Test-NewerJavaPackage" {

    It "Finds that <New> is newer than <Old>" -TestCases @(
        @{ New = "jdk-21.0.13+1"; Old = "jdk-21.0.9+10" }
        @{ New = "jdk-21.0.13.1+2"; Old = "jdk-21.0.13+11" }
        @{ New = "jdk-21.0.13+11"; Old = "jdk-21.0.13+9" }
        @{ New = "jdk-25.0.1+8"; Old = "jdk-25+36" }
        @{ New = "jdk8u482-b08"; Old = "jdk8u92-b14" }
        @{ New = "zulu21.52.15-ca-jdk21.0.13-win_x64"; Old = "zulu21.46.19-ca-jdk21.0.9-win_x64" }
        @{ New = "zulu21.52.15.1-ca-jdk21.0.13-win_x64"; Old = "zulu21.52.15-ca-jdk21.0.13-win_x64" }
    ) {
        Test-NewerJavaPackage -Name $New -OtherName $Old | Should -BeTrue
        Test-NewerJavaPackage -Name $Old -OtherName $New | Should -BeFalse
    }

    It "Does not compare other names" {
        Test-NewerJavaPackage -Name "renamed" -OtherName "jdk-21.0.13+1" | Should -BeFalse
        Test-NewerJavaPackage -Name "jdk-21.0.13+1" -OtherName "jdk-21.0.13+1" | Should -BeFalse
    }
}
