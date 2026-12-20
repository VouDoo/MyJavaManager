#Requires -Modules @{ ModuleName = "Pester"; ModuleVersion = "5.0.0" }

BeforeAll {
    . (Join-Path -Path $PSScriptRoot -ChildPath "../Source/Private/Interactive/Write-CommandError.ps1")

    function Test-Command {
        [CmdletBinding()]
        param ()
        $ErrorActionPreference = "Stop"
        try { throw "failure" } catch { Write-CommandError -Cmdlet $PSCmdlet -ErrorRecord $_ }
    }
}

Describe "Write-CommandError" {

    It "Can be caught without -ErrorAction" {
        { Test-Command } | Should -Throw "failure"
    }

    It "Can be caught with -ErrorAction Stop" {
        { Test-Command -ErrorAction Stop } | Should -Throw "failure"
    }

    It "Lets the caller go on with -ErrorAction <Action>" -TestCases @(
        @{ Action = "SilentlyContinue" }
        @{ Action = "Ignore" }
    ) {
        { Test-Command -ErrorAction $Action } | Should -Not -Throw
        Test-Command -ErrorAction $Action 2>&1 | Should -BeNullOrEmpty
    }

    It "Writes the error with -ErrorAction Continue" {
        "$(Test-Command -ErrorAction Continue 2>&1)" | Should -Be "failure"
    }
}
