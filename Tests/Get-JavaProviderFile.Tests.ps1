#Requires -Modules @{ ModuleName = "Pester"; ModuleVersion = "5.0.0" }

BeforeAll {
    . (Join-Path -Path $PSScriptRoot -ChildPath "../Source/Private/Java/Get-JavaProviderFile.ps1")

    function New-TestProviderDirectory([string] $Name, [string[]] $Files) {
        # Directory in the test drive holding empty files with the given names
        $Directory = Join-Path -Path $TestDrive -ChildPath $Name
        New-Item -Path $Directory -ItemType Directory -Force | Out-Null
        foreach ($File in $Files) {
            Set-Content -Path (Join-Path -Path $Directory -ChildPath $File) -Value "{}"
        }
        $Directory
    }
}

Describe "Get-JavaProviderFile" {

    BeforeAll {
        $BuiltIn = New-TestProviderDirectory -Name "builtin" -Files "Adoptium.json", "Other.json"
        $User = New-TestProviderDirectory -Name "user" -Files "adoptium.json", "Mine.json", "notes.txt"
        $Missing = Join-Path -Path $TestDrive -ChildPath "missing"
        $ProviderFiles = Get-JavaProviderFile -Directory $BuiltIn, $Missing, $User
    }

    It "Finds the JSON files of every directory, and only them" {
        @($ProviderFiles.Keys | Sort-Object) | Should -Be @("Adoptium", "Mine", "Other")
    }

    It "Lets a file replace the file of the same name in a previous directory" {
        $ProviderFiles["Adoptium"] | Should -BeLike "*user?adoptium.json"
        $ProviderFiles["Other"] | Should -BeLike "*builtin?Other.json"
    }

    It "Finds a provider whatever the case of its name" {
        $ProviderFiles.ContainsKey("MINE") | Should -BeTrue
    }

    It "Returns no provider when no directory exists" {
        (Get-JavaProviderFile -Directory $Missing).Count | Should -Be 0
    }
}
