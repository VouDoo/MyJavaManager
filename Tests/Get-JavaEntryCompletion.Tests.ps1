#Requires -Modules @{ ModuleName = "Pester"; ModuleVersion = "5.0.0" }

BeforeAll {
    # Load the functions directly from the sources
    $SourceDirectory = Join-Path -Path $PSScriptRoot -ChildPath "../Source"
    . (Join-Path -Path $SourceDirectory -ChildPath "Public/Get-JavaEntry.ps1")
    . (Join-Path -Path $SourceDirectory -ChildPath "Private/Interactive/Get-JavaEntryCompletion.ps1")
}

Describe "Get-JavaEntryCompletion" {

    BeforeAll {
        Mock -CommandName Get-JavaEntry -MockWith {
            "jdk-21.0.1", "my java", "it's" | ForEach-Object -Process { [pscustomobject]@{ Name = $_ } }
        }
    }

    It "Returns every name, quoted when needed" {
        Get-JavaEntryCompletion -WordToComplete "" | Should -Be @("jdk-21.0.1", "'my java'", "'it''s'")
    }

    It "Completes <Word>" -TestCases @(
        @{ Word = "JDK"; Expected = "jdk-21.0.1" }
        @{ Word = "'my j"; Expected = "'my java'" }
    ) {
        Get-JavaEntryCompletion -WordToComplete $Word | Should -Be $Expected
    }

    It "Returns nothing when the inventory is empty" {
        Mock -CommandName Get-JavaEntry
        @(Get-JavaEntryCompletion -WordToComplete "").Count | Should -Be 0
    }
}
