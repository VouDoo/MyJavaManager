#Requires -Modules @{ ModuleName = "Pester"; ModuleVersion = "5.0.0" }

BeforeAll {
    . (Join-Path -Path $PSScriptRoot -ChildPath "../Source/Private/Java/Get-ProjectJavaVersion.ps1")

    $Project = Join-Path -Path $TestDrive -ChildPath "project"
    $Directory = Join-Path -Path $Project -ChildPath "src"
    New-Item -Path $Directory -ItemType Directory | Out-Null
    Set-Content -Path (Join-Path -Path $Project -ChildPath ".myjavarc") -Value " 21 ", "ignored"
}

Describe "Get-ProjectJavaVersion" {

    It "Reads the first line of the file" {
        Get-ProjectJavaVersion -Path $Project | Should -Be "21"
    }

    It "Reads the file of a parent directory" {
        Get-ProjectJavaVersion -Path $Directory | Should -Be "21"
    }

    It "Skips the empty lines" {
        $Other = Join-Path -Path $TestDrive -ChildPath "other"
        New-Item -Path $Other -ItemType Directory | Out-Null
        Set-Content -Path (Join-Path -Path $Other -ChildPath ".myjavarc") -Value "", " 17 ", "21"
        Get-ProjectJavaVersion -Path $Other | Should -Be "17"
    }

    It "Reads <Expected> from <Content> in a .java-version file" -TestCases @(
        @{ Content = "21"; Expected = "21" }
        @{ Content = "21.0.9"; Expected = "21.0.9", "21" }
        @{ Content = "1.8"; Expected = "8" }
        @{ Content = "1.8.0.292"; Expected = "8.0.292", "8" }
        @{ Content = "11"; Expected = "11" }
        @{ Content = "temurin-21.0.9+10"; Expected = "21.0.9", "21" }
        @{ Content = "openjdk64-17.0.2"; Expected = "17.0.2", "17" }
        @{ Content = "semeru-openj9-17.0.5+8_openj9-0.35.0"; Expected = "17.0.5", "17" }
        @{ Content = "21.0"; Expected = "21" }
        @{ Content = "system"; Expected = "" }
    ) {
        Set-Content -Path (Join-Path -Path $TestDrive -ChildPath ".java-version") -Value $Content
        Get-ProjectJavaVersion -Path $TestDrive | Should -Be $Expected
        Get-ProjectJavaVersion -Path $Project | Should -Be "21" -Because ".myjavarc is closer"
        Remove-Item -Path (Join-Path -Path $TestDrive -ChildPath ".java-version") -Force
    }

    It "Prefers .myjavarc in the same directory" {
        Set-Content -Path (Join-Path -Path $Project -ChildPath ".java-version") -Value "8"
        Get-ProjectJavaVersion -Path $Project | Should -Be "21"
    }

    It "Returns nothing outside a project" {
        Get-ProjectJavaVersion -Path $TestDrive | Should -BeNullOrEmpty
    }
}
