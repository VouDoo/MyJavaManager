#Requires -Modules @{ ModuleName = "Pester"; ModuleVersion = "5.0.0" }

BeforeAll {
    # Load the classes and the functions directly from the sources
    $SourceDirectory = Join-Path -Path $PSScriptRoot -ChildPath "../Source"
    Get-ChildItem -Path (Join-Path -Path $SourceDirectory -ChildPath "Classes") -Filter "*.ps1" | Sort-Object -Property Name | ForEach-Object -Process {
        . $_.FullName
    }
    foreach ($Function in "Get-JavaProviderFile", "Get-JavaVersion", "Test-JavaHomeDirectory", "Test-NewerJavaPackage") {
        . (Join-Path -Path $SourceDirectory -ChildPath "Private/Java/$Function.ps1")
    }
    foreach ($Function in "Get-JavaEntry", "Install-Java", "Remove-JavaEntry", "Switch-JavaVersion", "Update-Java") {
        . (Join-Path -Path $SourceDirectory -ChildPath "Public/$Function.ps1")
    }

    $Packages = Join-Path -Path $HOME -ChildPath ".myjavamanager\packages"
    $OldPackages = Join-Path -Path $HOME -ChildPath ".java_packages"
    function New-TestEntry([string] $Name, [string] $Path) {
        [pscustomobject]@{ Name = $Name; Path = Join-Path -Path $Packages -ChildPath $Path }
    }
}

Describe "Update-Java" {

    BeforeEach {
        $SavedJavaHome = $env:JAVA_HOME
        $env:JAVA_HOME = $null
        $LatestInstalled = $false

        Mock -CommandName Get-JavaProviderFile -MockWith { @{ Adoptium = "Adoptium.json"; Fixed = "Fixed.json" } }
        Mock -CommandName Get-JavaEntry -MockWith { New-TestEntry -Name "old" -Path "jdk-21.0.9" }
        Mock -CommandName Get-JavaVersion -MockWith { "jdk-21.0.9.0" }
        Mock -CommandName Test-JavaHomeDirectory -MockWith { $true }
        Mock -CommandName Test-Path -MockWith { $LatestInstalled }
        Mock -CommandName New-Object -ParameterFilter { $TypeName -eq "JavaProvider" } -MockWith {
            $Definition = [pscustomobject]@{ package = [pscustomobject]@{ uri = if ("$ArgumentList" -eq "Adoptium.json") { "https://example.test" } } }
            [pscustomobject]@{ Definition = $Definition } | Add-Member -MemberType ScriptMethod -Name GetPackage -PassThru -Value {
                [JavaPackage]::new("jdk-21.0.13", "https://example.test/jdk.zip", "0" * 64)
            }
        }
        Mock -CommandName Install-Java
        Mock -CommandName Remove-JavaEntry
        Mock -CommandName Switch-JavaVersion
        Mock -CommandName Write-Warning
    }

    AfterEach {
        $env:JAVA_HOME = $SavedJavaHome
    }

    It "Installs the latest update from the same provider, and keeps the previous one" {
        Update-Java 6>$null
        Should -Invoke -CommandName Install-Java -Times 1 -Exactly -ParameterFilter { $Version -eq 21 -and $Provider -eq "Adoptium" }
        Should -Invoke -CommandName Switch-JavaVersion -Times 0 -Exactly
        Should -Invoke -CommandName Remove-JavaEntry -Times 0 -Exactly
    }

    It "Replaces the previous update in use, then removes it with -RemoveOld" {
        $env:JAVA_HOME = (New-TestEntry -Name "old" -Path "jdk-21.0.9").Path
        Update-Java -RemoveOld 6>$null
        Should -Invoke -CommandName Switch-JavaVersion -Times 1 -Exactly -ParameterFilter { $Path -like "*jdk-21.0.13" -and $Target -eq "Process" }
        Should -Invoke -CommandName Remove-JavaEntry -Times 1 -Exactly -ParameterFilter { $Name -eq "old" -and $RemoveDirectory }
    }

    Context "With the automatic switch, in a project" {

        BeforeEach {
            $Old = (New-TestEntry -Name "old" -Path "jdk-21.0.9").Path
            $New = (New-TestEntry -Name "new" -Path "jdk-21.0.13").Path
            Mock -CommandName Switch-JavaVersion -MockWith { $env:JAVA_HOME = $Path }
        }

        AfterEach {
            $script:AutoSwitchJavaHome = $script:AutoSwitchLastJavaHome = $null
        }

        It "Does not take the update of the Java version of the project for a choice of the user" {
            $script:AutoSwitchJavaHome = "previous"
            $script:AutoSwitchLastJavaHome = $env:JAVA_HOME = $Old
            Update-Java 6>$null
            $env:JAVA_HOME | Should -Be $New
            $script:AutoSwitchLastJavaHome | Should -Be $New
            $script:AutoSwitchJavaHome | Should -Be "previous"
        }

        It "Goes back to the update of the previous Java version when leaving the project" {
            $script:AutoSwitchJavaHome = $Old
            $script:AutoSwitchLastJavaHome = $env:JAVA_HOME = "project"
            Update-Java 6>$null
            $env:JAVA_HOME | Should -Be "project"
            $script:AutoSwitchJavaHome | Should -Be $New
        }
    }

    It "Installs nothing when the latest update is installed" {
        $LatestInstalled = $true
        Mock -CommandName Get-JavaEntry -MockWith {
            New-TestEntry -Name "old" -Path "jdk-21.0.9"
            New-TestEntry -Name "latest" -Path "jdk-21.0.13"
        }
        Update-Java -RemoveOld 6>$null
        Should -Invoke -CommandName Install-Java -Times 0 -Exactly
        Should -Invoke -CommandName Remove-JavaEntry -Times 1 -Exactly -ParameterFilter { $Name -eq "old" }
    }

    It "Keeps the previous update when the latest one is installed but not in the inventory" {
        $LatestInstalled = $true
        Update-Java -RemoveOld 6>$null
        Should -Invoke -CommandName Install-Java -Times 0 -Exactly
        Should -Invoke -CommandName Remove-JavaEntry -Times 0 -Exactly
        Should -Invoke -CommandName Write-Warning -Times 1 -Exactly
    }

    It "Updates the packages of the versions before 0.10.0, to the current directory" {
        Mock -CommandName Get-JavaEntry -MockWith { [pscustomobject]@{ Name = "old"; Path = Join-Path -Path $OldPackages -ChildPath "jdk-21.0.9" } }
        $env:JAVA_HOME = (Get-JavaEntry).Path
        Update-Java -RemoveOld 6>$null
        Should -Invoke -CommandName Install-Java -Times 1 -Exactly -ParameterFilter { $Provider -eq "Adoptium" }
        Should -Invoke -CommandName Switch-JavaVersion -Times 1 -Exactly -ParameterFilter { $Path -eq (Join-Path -Path $Packages -ChildPath "jdk-21.0.13") }
        Should -Invoke -CommandName Remove-JavaEntry -Times 1 -Exactly -ParameterFilter { $Name -eq "old" }
    }

    It "Does not install again the latest update of the versions before 0.10.0" {
        Mock -CommandName Get-JavaEntry -MockWith { [pscustomobject]@{ Name = "latest"; Path = Join-Path -Path $OldPackages -ChildPath "jdk-21.0.13" } }
        Update-Java -RemoveOld 6>$null
        Should -Invoke -CommandName Install-Java -Times 0 -Exactly
        Should -Invoke -CommandName Remove-JavaEntry -Times 0 -Exactly
    }

    It "Removes nothing when the installation fails" {
        Mock -CommandName Install-Java -MockWith { throw "failure" }
        Update-Java -RemoveOld 6>$null
        Should -Invoke -CommandName Remove-JavaEntry -Times 0 -Exactly
        Should -Invoke -CommandName Write-Warning -Times 1 -Exactly
    }

    It "Changes nothing with -WhatIf" {
        Update-Java -RemoveOld -WhatIf 6>$null
        Should -Invoke -CommandName Install-Java -Times 0 -Exactly
        Should -Invoke -CommandName Remove-JavaEntry -Times 0 -Exactly
    }

    It "Ignores the Java versions that Install-Java did not install" {
        Mock -CommandName Get-JavaEntry -MockWith { [pscustomobject]@{ Name = "mine"; Path = Join-Path -Path $TestDrive -ChildPath "jdk-21" } }
        Update-Java 6>$null
        Should -Invoke -CommandName Install-Java -Times 0 -Exactly
    }

    It "Neither replaces nor removes an exact version (<Directory>)" -TestCases @(
        @{ Directory = "jdk-21.0.2" }
        @{ Directory = Join-Path -Path "Fixed" -ChildPath "jdk-21.0.2" }
    ) {
        $Exact = Join-Path -Path $HOME -ChildPath ".myjavamanager\exact" | Join-Path -ChildPath $Directory
        Mock -CommandName Get-JavaEntry -MockWith { [pscustomobject]@{ Name = "exact"; Path = $Exact } }
        $env:JAVA_HOME = $Exact
        Update-Java -RemoveOld 6>$null
        foreach ($Command in "Install-Java", "Switch-JavaVersion", "Remove-JavaEntry") { Should -Invoke -CommandName $Command -Times 0 -Exactly }
    }

    It "Does nothing when the inventory is empty" {
        Mock -CommandName Get-JavaEntry
        "$(Update-Java 6>&1)" | Should -BeLike "*nothing to update*"
        Should -Invoke -CommandName Install-Java -Times 0 -Exactly
        Should -Invoke -CommandName Write-Warning -Times 0 -Exactly
    }

    It "Updates only the Java versions of -Version" {
        Update-Java -Version 17, 25 6>$null
        Should -Invoke -CommandName Install-Java -Times 0 -Exactly
        Update-Java -Version 17, 21 6>$null
        Should -Invoke -CommandName Install-Java -Times 1 -Exactly
    }

    It "Keeps an update that is newer than the one of the provider" {
        Mock -CommandName Get-JavaEntry -MockWith { New-TestEntry -Name "newer" -Path "jdk-21.0.14" }
        "$(Update-Java -RemoveOld 6>&1)" | Should -BeLike "*`"newer`" is newer*"
        Should -Invoke -CommandName Install-Java -Times 0 -Exactly
        Should -Invoke -CommandName Remove-JavaEntry -Times 0 -Exactly
    }

    It "Warns about a Java entry whose directory is missing" {
        Mock -CommandName Test-JavaHomeDirectory -MockWith { $false }
        Update-Java 6>$null
        Should -Invoke -CommandName Install-Java -Times 0 -Exactly
        Should -Invoke -CommandName Write-Warning -Times 1 -Exactly
    }

    It "Skips the providers without an API" {
        Mock -CommandName Get-JavaEntry -MockWith { New-TestEntry -Name "fixed" -Path (Join-Path -Path "Fixed" -ChildPath "jdk-21.0.9") }
        Update-Java 6>$null
        Should -Invoke -CommandName Install-Java -Times 0 -Exactly
        Should -Invoke -CommandName Write-Warning -Times 1 -Exactly
    }
}
