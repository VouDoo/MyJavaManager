#Requires -Modules @{ ModuleName = "Pester"; ModuleVersion = "5.0.0" }

BeforeAll {
    # Load the functions directly from the sources
    $SourceDirectory = Join-Path -Path $PSScriptRoot -ChildPath "../Source"
    foreach ($Function in "Find-JavaEntry", "Get-ProjectJavaVersion", "Invoke-JavaAutoSwitch") {
        . (Join-Path -Path $SourceDirectory -ChildPath "Private/Java/$Function.ps1")
    }
    . (Join-Path -Path $SourceDirectory -ChildPath "Public/Switch-JavaVersion.ps1")

    foreach ($Project in @{ Name = "java21"; Version = "21" }, @{ Name = "java99"; Version = "99" }) {
        $Directory = Join-Path -Path $TestDrive -ChildPath $Project.Name
        New-Item -Path (Join-Path -Path $Directory -ChildPath "src") -ItemType Directory | Out-Null
        Set-Content -Path (Join-Path -Path $Directory -ChildPath ".myjavarc") -Value $Project.Version
    }
}

Describe "Invoke-JavaAutoSwitch" {

    BeforeEach {
        $SavedJavaHome = $env:JAVA_HOME
        $env:JAVA_HOME = "previous"
        $script:AutoSwitchLocation = $script:AutoSwitchVersion = $script:AutoSwitchJavaHome = $null
        Mock -CommandName Find-JavaEntry -MockWith { if ($Version -eq "21") { [pscustomobject]@{ Path = "jdk-21" } } }
        Mock -CommandName Switch-JavaVersion -MockWith { $env:JAVA_HOME = $Path }
        Mock -CommandName Write-Warning
        Push-Location -Path $TestDrive
    }

    AfterEach {
        Pop-Location
        $env:JAVA_HOME = $SavedJavaHome
    }

    It "Switches once in a project, and back when leaving it" {
        foreach ($Location in "java21", "src") {
            Set-Location -Path $Location
            Invoke-JavaAutoSwitch
            $env:JAVA_HOME | Should -Be "jdk-21"
        }
        Should -Invoke -CommandName Switch-JavaVersion -Times 1 -Exactly -ParameterFilter { $Target -eq "Process" }

        Set-Location -Path $TestDrive
        Invoke-JavaAutoSwitch
        $env:JAVA_HOME | Should -Be "previous"
    }

    It "Does nothing outside a project" {
        Invoke-JavaAutoSwitch
        Should -Invoke -CommandName Switch-JavaVersion -Times 0 -Exactly
    }

    It "Warns once when the Java version is not in the inventory" {
        foreach ($Location in "java99", "src") {
            Set-Location -Path $Location
            Invoke-JavaAutoSwitch
        }
        Should -Invoke -CommandName Write-Warning -Times 1 -Exactly
        $env:JAVA_HOME | Should -Be "previous"
    }

    It "Does not keep the Java version of another project when the one of the project is not in the inventory" {
        foreach ($Location in "java21", "../java99") {
            Set-Location -Path $Location
            Invoke-JavaAutoSwitch
        }
        $env:JAVA_HOME | Should -Be "previous"
    }

    It "Does not break the prompt when the switch fails" {
        Mock -CommandName Switch-JavaVersion -MockWith { throw "failure" }
        Set-Location -Path "java21"
        { Invoke-JavaAutoSwitch } | Should -Not -Throw
        Should -Invoke -CommandName Write-Warning -Times 1 -Exactly
    }
}
