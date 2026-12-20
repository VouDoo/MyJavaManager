#Requires -Modules @{ ModuleName = "Pester"; ModuleVersion = "5.0.0" }

BeforeAll {
    # Load the functions directly from the sources
    $SourceDirectory = Join-Path -Path $PSScriptRoot -ChildPath "../Source"
    Get-ChildItem -Path (Join-Path -Path $SourceDirectory -ChildPath "Classes") -Filter "*.ps1" | Sort-Object -Property Name | ForEach-Object -Process {
        . $_.FullName
    }
    foreach ($Function in "Find-JavaEntry", "Get-JavaVersion", "Get-ProjectJavaVersion", "Invoke-JavaAutoSwitch", "Test-JavaHomeDirectory") {
        . (Join-Path -Path $SourceDirectory -ChildPath "Private/Java/$Function.ps1")
    }
    . (Join-Path -Path $SourceDirectory -ChildPath "Public/Add-JavaEntry.ps1")
    . (Join-Path -Path $SourceDirectory -ChildPath "Public/Switch-JavaVersion.ps1")

    foreach ($Project in @{ Name = "java21"; Version = "21" }, @{ Name = "java99"; Version = "99" }, @{ Name = "deleted"; Version = "deleted" }) {
        $Directory = Join-Path -Path $TestDrive -ChildPath $Project.Name
        New-Item -Path (Join-Path -Path $Directory -ChildPath "src") -ItemType Directory | Out-Null
        Set-Content -Path (Join-Path -Path $Directory -ChildPath ".myjavarc") -Value $Project.Version
    }
}

Describe "Invoke-JavaAutoSwitch" {

    BeforeEach {
        $SavedJavaHome = $env:JAVA_HOME
        $env:JAVA_HOME = "previous"
        $script:AutoSwitchLocation = $script:AutoSwitchVersion = $script:AutoSwitchJavaHome = $script:AutoSwitchLastJavaHome = $null
        Mock -CommandName Find-JavaEntry -MockWith { if ($Version -ne "99") { [pscustomobject]@{ Path = "jdk-$Version" } } }
        Mock -CommandName Test-JavaHomeDirectory -MockWith { $Path -ne "jdk-deleted" }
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

    It "Keeps the Java version chosen in the project when leaving it" {
        Set-Location -Path "java21"
        Invoke-JavaAutoSwitch
        $env:JAVA_HOME = "chosen"
        Set-Location -Path $TestDrive
        Invoke-JavaAutoSwitch
        $env:JAVA_HOME | Should -Be "chosen"
    }

    It "Uses the exact update of a .java-version file, or else the latest one" {
        $Project = New-Item -Path (Join-Path -Path $TestDrive -ChildPath "exact") -ItemType Directory
        Set-Content -Path (Join-Path -Path $Project -ChildPath ".java-version") -Value "21.0.2"
        Set-Location -Path $Project
        Invoke-JavaAutoSwitch
        $env:JAVA_HOME | Should -Be "jdk-21.0.2"

        $script:AutoSwitchLocation = $null
        Mock -CommandName Find-JavaEntry -ParameterFilter { $Version -eq "21.0.2" }
        Invoke-JavaAutoSwitch
        $env:JAVA_HOME | Should -Be "jdk-21"
        Should -Invoke -CommandName Write-Warning -Times 0 -Exactly
    }

    It "Asks for a Java version that Install-Java accepts, not for the numbering of a vendor" {
        $Project = New-Item -Path (Join-Path -Path $TestDrive -ChildPath "vendor") -ItemType Directory
        Set-Content -Path (Join-Path -Path $Project -ChildPath ".java-version") -Value "zulu-99.32.17.0"
        Mock -CommandName Find-JavaEntry
        Set-Location -Path $Project
        Invoke-JavaAutoSwitch
        Should -Invoke -CommandName Write-Warning -Times 1 -Exactly -ParameterFilter { $Message -like '*uses Java "99",*' }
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

    It "Does not keep the Java version of another project when the one of the project is missing (<Project>)" -TestCases @(
        @{ Project = "java99" }
        @{ Project = "deleted" }
    ) {
        foreach ($Location in "java21", "../$Project") {
            Set-Location -Path $Location
            Invoke-JavaAutoSwitch
        }
        $env:JAVA_HOME | Should -Be "previous"
    }

    Context "When a Java entry is added in the project" {

        BeforeEach {
            $script:Installed = $false
            Mock -CommandName Find-JavaEntry -MockWith { if ($Installed) { [pscustomobject]@{ Path = "jdk-$Version" } } }
            Mock -CommandName Get-JavaVersion -MockWith { "jdk-99" }
            Mock -CommandName New-Object -MockWith {
                [pscustomobject]@{ Path = "inventory.json" } |
                    Add-Member -MemberType ScriptMethod -Name ReadFile -Value { } -PassThru |
                    Add-Member -MemberType ScriptMethod -Name SaveFile -Value { } -PassThru |
                    Add-Member -MemberType ScriptMethod -Name AssertNewName -Value { } -PassThru |
                    Add-Member -MemberType ScriptMethod -Name AddJavaEntry -Value { } -PassThru |
                    Add-Member -MemberType ScriptMethod -Name Lock -Value { } -PassThru |
                    Add-Member -MemberType ScriptMethod -Name Unlock -Value { } -PassThru
            }
            Set-Location -Path "java99"
            Invoke-JavaAutoSwitch
        }

        It "Switches at the next prompt, and back when leaving the project" {
            $script:Installed = $true
            Add-JavaEntry -Path "jdk-99" 6>$null
            Invoke-JavaAutoSwitch
            $env:JAVA_HOME | Should -Be "jdk-99"
            Set-Location -Path $TestDrive
            Invoke-JavaAutoSwitch
            $env:JAVA_HOME | Should -Be "previous"
        }

        It "Goes back to the previous Java version when leaving the project before the next prompt" {
            $script:Installed = $true
            Set-Location -Path "../java21"
            Invoke-JavaAutoSwitch
            $env:JAVA_HOME | Should -Be "jdk-21"
            Add-JavaEntry -Path "jdk-99" 6>$null
            Set-Location -Path $TestDrive
            Invoke-JavaAutoSwitch
            $env:JAVA_HOME | Should -Be "previous"
        }

        It "Keeps the Java version chosen in the meantime" {
            $script:Installed = $true
            $env:JAVA_HOME = "chosen"
            Add-JavaEntry -Path "jdk-99" 6>$null
            Invoke-JavaAutoSwitch
            $env:JAVA_HOME | Should -Be "chosen"
        }
    }

    It "Does not break the prompt when the switch fails" {
        Mock -CommandName Switch-JavaVersion -MockWith { throw "failure" }
        Set-Location -Path "java21"
        { Invoke-JavaAutoSwitch } | Should -Not -Throw
        Should -Invoke -CommandName Write-Warning -Times 1 -Exactly
    }
}
