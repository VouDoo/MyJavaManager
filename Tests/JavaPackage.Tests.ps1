#Requires -Modules @{ ModuleName = "Pester"; ModuleVersion = "5.0.0" }

BeforeAll {
    # Load the classes directly from the sources (in the same order as the build),
    # so the tests run without building or importing the module.
    $ClassesDirectory = Join-Path -Path $PSScriptRoot -ChildPath "../Source/Classes"
    Get-ChildItem -Path $ClassesDirectory -Filter "*.ps1" | Sort-Object -Property Name | ForEach-Object -Process {
        . $_.FullName
    }
    . (Join-Path -Path $PSScriptRoot -ChildPath "../Source/Private/Java/Test-JavaHomeDirectory.ps1")

    function New-TestPackage {
        # Package whose archive is a local ZIP file containing the given top-level directories
        param ([string[]] $RootDirectories, [string] $Checksum)
        $Source = Join-Path -Path $TestDrive -ChildPath "source_$(New-Guid)"
        foreach ($Directory in $RootDirectories) {
            $Bin = Join-Path -Path $Source -ChildPath "$Directory\bin"
            New-Item -Path $Bin -ItemType Directory | Out-Null
            Set-Content -Path (Join-Path -Path $Bin -ChildPath "java.exe") -Value "fake"
        }
        $Archive = "$Source.zip"
        Compress-Archive -Path (Join-Path -Path $Source -ChildPath "*") -DestinationPath $Archive
        if (-not $Checksum) { $Checksum = (Get-FileHash -Path $Archive -Algorithm SHA256).Hash }
        [JavaPackage]::new("test", ([System.Uri] $Archive).AbsoluteUri, $Checksum)
    }
}

Describe "JavaPackage.Download" {

    BeforeEach {
        $Destination = Join-Path -Path $TestDrive -ChildPath "packages_$(New-Guid)"
        New-Item -Path $Destination -ItemType Directory | Out-Null
        $Temp = Join-Path -Path $TestDrive -ChildPath "temp"
    }

    It "Installs the top-level directory of the archive, whatever its name" {
        $Package = New-TestPackage -RootDirectories "jdk-any-name"
        $Item = $Package.Download($Destination, $Temp)
        $Item.Name | Should -Be "jdk-any-name"
        Join-Path -Path $Destination -ChildPath "jdk-any-name\bin\java.exe" | Should -Exist
        $Temp | Should -Not -Exist
    }

    It "Keeps the temporary files of another download" {
        $Other = New-Item -Path (Join-Path -Path $Temp -ChildPath "other") -ItemType Directory
        $Package = New-TestPackage -RootDirectories "jdk-any-name"
        $Package.Download($Destination, $Temp)
        (Get-ChildItem -Path $Temp).Name | Should -Be "other"
        Remove-Item -Path $Other, $Temp
    }

    It "Does not ask to remove a temporary directory that could not be created" {
        Mock -CommandName Write-Warning
        $File = Join-Path -Path $TestDrive -ChildPath "file"
        Set-Content -Path $File -Value ""
        $Package = New-TestPackage -RootDirectories "jdk-any-name"
        { $ErrorActionPreference = "Stop"; $Package.Download($Destination, $File) } | Should -Throw "Cannot download Java package*"
        Should -Invoke -CommandName Write-Warning -Times 0 -Exactly
    }

    It "Fails when the checksum does not match" {
        $Package = New-TestPackage -RootDirectories "jdk" -Checksum ("0" * 64)
        { $Package.Download($Destination, $Temp) } | Should -Throw "*checksum does not match*"
    }

    It "Fails before the download when the package is already installed" {
        New-Item -Path (Join-Path -Path $Destination -ChildPath "jdk") -ItemType Directory | Out-Null
        $Package = [JavaPackage]::new("jdk.zip", "file:///missing.zip", "0" * 64)
        { $Package.Download($Destination, $Temp) } | Should -Throw "*jdk`" already exists*Add-JavaEntry -Path*-CustomName*"
    }

    It "Fails when the archive has more than one top-level directory" {
        $Package = New-TestPackage -RootDirectories "jdk-a", "jdk-b"
        { $Package.Download($Destination, $Temp) } | Should -Throw "*single top-level directory*"
    }

    It "Installs nothing when the archive is not a Java home directory" {
        # The Java home is one level too deep
        $Package = New-TestPackage -RootDirectories "outer\jdk"
        { $Package.Download($Destination, $Temp) } | Should -Throw "*not a Java home directory*"
        Get-ChildItem -Path $Destination -Force | Should -BeNullOrEmpty
    }
}

Describe "JavaPackage classes" {

    It "Have no type literal from an assembly that Windows PowerShell 5.1 does not load by default" {
        Get-ChildItem -Path $ClassesDirectory -Filter "*.ps1" | Select-String -Pattern "[System.IO.Compression." -SimpleMatch | Should -BeNullOrEmpty
    }
}

Describe "JavaPackage.ResolveRedirect" {

    It "Follows <Location>" -TestCases @(
        @{ Location = "https://cdn.test/jdk.zip"; Expected = "https://cdn.test/jdk.zip" }
        @{ Location = "/files/jdk.zip"; Expected = "https://example.test/files/jdk.zip" }
    ) {
        [JavaPackage]::ResolveRedirect("https://example.test/latest", $Location) | Should -Be $Expected
    }

    It "Refuses <Location>" -TestCases @(
        @{ Location = "http://cdn.test/jdk.zip" }
        @{ Location = "file:///C:/jdk.zip" }
    ) {
        { [JavaPackage]::ResolveRedirect("https://example.test/latest", $Location) } | Should -Throw "*only HTTPS is allowed*"
    }
}

Describe "JavaPackage constructor" {

    It "Refuses <Uri>" -TestCases @(
        @{ Uri = "http://example.test/jdk.zip" }
        @{ Uri = "file://server/share/jdk.zip" }
        @{ Uri = "\\server\share\jdk.zip" }
        @{ Uri = "not a uri" }
    ) {
        { [JavaPackage]::new("jdk", $Uri, ("0" * 64)) } | Should -Throw "*only HTTPS and local file URIs are allowed*"
    }

    It "Refuses a checksum that is not a SHA256" {
        { [JavaPackage]::new("jdk", "https://example.test/jdk.zip", ("0" * 40)) } | Should -Throw "*not a SHA256 checksum*"
    }
}
