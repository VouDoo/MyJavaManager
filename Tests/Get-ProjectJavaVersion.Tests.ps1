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

    It "Returns nothing outside a project" {
        Get-ProjectJavaVersion -Path $TestDrive | Should -BeNullOrEmpty
    }
}
