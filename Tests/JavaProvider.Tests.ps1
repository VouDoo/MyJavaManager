#Requires -Modules @{ ModuleName = "Pester"; ModuleVersion = "5.0.0" }

BeforeAll {
    # Load the classes directly from the sources (in the same order as the build),
    # so the tests run without building or importing the module.
    $ClassesDirectory = Join-Path -Path $PSScriptRoot -ChildPath "../Source/Classes"
    Get-ChildItem -Path $ClassesDirectory -Filter "*.ps1" | Sort-Object -Property Name | ForEach-Object -Process {
        . $_.FullName
    }

    # file:// URI of the test drive, to which a file name (possibly a template) is appended
    $TestDriveUri = ([System.Uri] $TestDrive).AbsoluteUri

    function New-TestFile {
        # Write a file in the test drive and return its file:// URI
        param ([string] $Name, [string] $Content)
        $Path = Join-Path -Path $TestDrive -ChildPath $Name
        Set-Content -Path $Path -Value $Content
        ([System.Uri] $Path).AbsoluteUri
    }

    function New-TestProvider {
        # Provider from a definition (hashtable) written as a JSON file
        param ([string] $Name, [hashtable] $Definition)
        $Path = Join-Path -Path $TestDrive -ChildPath "$Name.json"
        $Definition | ConvertTo-Json -Depth 10 | Set-Content -Path $Path
        [JavaProvider]::new($Path)
    }
}

Describe "JavaProvider" {

    Context "Built-in providers" {

        It "<_>.json is a valid provider" -ForEach "Adoptium", "Zulu" {
            $Provider = [JavaProvider]::new((Join-Path -Path $PSScriptRoot -ChildPath "../Source/Data/Providers/$_.json"))
            $Provider.Name | Should -Be $_
        }
    }

    Context "Package read from an API" {

        BeforeAll {
            $VersionsUri = New-TestFile -Name "versions.json" -Content '{ "all": [17, 21, 25], "lts": [17, 21, 25] }'
            New-TestFile -Name "assets_21.json" -Content (ConvertTo-Json -Depth 10 -InputObject @(
                    @{ arch = "arm"; os = "windows"; file = @{ link = "https://example.test/arm.zip"; sha = "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa" }; release = "jdk-21-arm" }
                    @{ arch = "amd"; os = "linux"; file = @{ link = "https://example.test/linux.zip"; sha = "bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb" }; release = "jdk-21-linux" }
                    @{ arch = "amd"; os = "windows"; file = @{ link = "https://example.test/x64.zip"; sha = "cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc" }; release = "jdk-21-x64" }
                )) | Out-Null
            $Provider = New-TestProvider -Name "Api" -Definition @{
                architectures = @{ x64 = "amd" }
                versions      = @{ uri = $VersionsUri; available = "all"; lts = "lts" }
                package       = @{
                    uri      = "$TestDriveUri/assets_{version}.json"
                    filter   = @{ "os" = "windows"; "arch" = "{arch}" }
                    name     = "release"
                    link     = "file.link"
                    checksum = "file.sha"
                }
            }
        }

        It "Reads the versions from the API" {
            $Provider.GetAvailableVersions() | Should -Be @(17, 21, 25)
            $Provider.GetLtsVersions() | Should -Be @(17, 21, 25)
        }

        It "Returns the first package matching the filter" {
            $Package = $Provider.GetPackage(21, "x64")
            $Package.Name | Should -Be "jdk-21-x64"
            $Package.Uri | Should -Be "https://example.test/x64.zip"
            $Package.Checksum | Should -Be "cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc"
        }

        It "Fails for an architecture the provider does not list" {
            { $Provider.GetPackage(21, "ARM64") } | Should -Throw "*no package for ARM64*"
        }
    }

    Context "All the packages of a Java version" {

        BeforeAll {
            $Sha = "c" * 64
            New-TestFile -Name "all_21.json" -Content (ConvertTo-Json -Depth 10 -InputObject @(
                    @{ number = 21, 0, 2; name = "jdk-21.0.2"; links = @(@{ link = "https://example.test/2.zip" }); sha = $Sha }
                    @{ number = 21, 0, 13, 1; name = "jdk-21.0.13.1"; links = @(@{ link = "https://example.test/13.1.zip" }); sha = $Sha }
                    @{ number = 21, 0, 13, 0, 3; name = "jdk-21.0.13"; links = @(@{ link = "https://example.test/13.zip" }); sha = $Sha }
                    @{ number = 21, 0, 2; name = "jdk-21.0.2-first-build"; links = @(@{ link = "https://example.test/2b.zip" }); sha = $Sha }
                    @{ number = 21, 0, 1; name = "without checksum"; links = @(@{ link = "https://example.test/1.zip" }) }
                    @{ number = @(21); name = "jdk-21"; links = @(@{ link = "https://example.test/0.zip" }); sha = $Sha }
                )) | Out-Null
            $Definition = @{
                architectures = @{ x64 = "x64"; ARM64 = "x64" }
                versions      = @{ available = @(21); lts = @(21) }
                package       = @{ name = "jdk"; link = "https://example.test/jdk.zip"; checksumUri = "https://example.test/jdk.sha256" }
            }
            $AllPackages = @{
                uri      = "$TestDriveUri/all_{version}.json"
                version  = "number.0", "number.1", "number.2", "number.3"
                name     = "name"
                link     = "links.0.link"
                checksum = "sha"
            }
        }

        It "Returns the latest update first, and the first one of the provider for the same version" {
            $Packages = (New-TestProvider -Name "All" -Definition ($Definition + @{ allPackages = $AllPackages })).GetAllPackages(21)
            $Packages.Version | Should -Be "21.0.13.1", "21.0.13", "21.0.2", "21.0.2", "21.0.0"
            $Packages.Name | Should -Be "jdk-21.0.13.1", "jdk-21.0.13", "jdk-21.0.2", "jdk-21.0.2-first-build", "jdk-21"
            $Packages[2].Link | Should -Be "https://example.test/2.zip"
        }

        It "Tells when the provider has no such list" {
            { (New-TestProvider -Name "None" -Definition $Definition).GetAllPackages(21) } | Should -Throw "*None has no list of updates*"
        }

        It "Lists the missing fields" {
            { New-TestProvider -Name "Incomplete" -Definition ($Definition + @{ allPackages = @{ uri = "https://example.test" } }) } |
                Should -Throw '*"allPackages.version" is missing*"allPackages.checksum" is missing*'
        }
    }

    Context "Package at a known address" {

        BeforeAll {
            New-TestFile -Name "aarch64-21.sha256" -Content "dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd *package.zip" | Out-Null
            $Provider = New-TestProvider -Name "Direct" -Definition @{
                architectures = @{ x64 = "x64"; ARM64 = "aarch64" }
                versions      = @{ available = @(11, 21); lts = @(21) }
                package       = @{
                    name        = "direct-{version}"
                    link        = "https://example.test/jdk-{version}-{arch}.zip"
                    checksumUri = "$TestDriveUri/{arch}-{version}.sha256"
                }
            }
        }

        It "Uses the versions of the file" {
            $Provider.GetAvailableVersions() | Should -Be @(11, 21)
            $Provider.GetLtsVersions() | Should -Be @(21)
        }

        It "Expands the templates and reads the checksum file" {
            $Package = $Provider.GetPackage(21, "ARM64")
            $Package.Name | Should -Be "direct-21"
            $Package.Uri | Should -Be "https://example.test/jdk-21-aarch64.zip"
            $Package.Checksum | Should -Be "dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd"
        }
    }

    Context "Versions read from an API" {

        BeforeAll {
            function New-VersionsProvider([hashtable] $Versions) {
                New-TestProvider -Name "Versions" -Definition @{
                    architectures = @{ x64 = "amd"; ARM64 = "amd" }
                    versions      = $Versions
                    package       = @{ name = "jdk"; link = "https://example.test/jdk.zip"; checksumUri = "https://example.test/jdk.sha256" }
                }
            }
        }

        It "Reads the versions from a list of packages, without duplicates" {
            New-TestFile -Name "packages_amd.json" -Content '[{ "java_version": [21, 0, 2] }, { "java_version": [21, 0, 1] }, { "java_version": [8, 0, 5] }]' | Out-Null
            $Provider = New-VersionsProvider @{ uri = "$TestDriveUri/packages_{arch}.json"; available = "java_version.0"; lts = @() }
            $Provider.GetAvailableVersions() | Should -Be @(8, 21)
        }

        It "Reads the LTS versions from their own URI" {
            $LtsUri = New-TestFile -Name "lts.json" -Content '{ "lts": [17, 21] }'
            $Provider = New-VersionsProvider @{ available = @(21, 22); ltsUri = $LtsUri; lts = "lts" }
            $Provider.GetAvailableVersions() | Should -Be @(21, 22)
            $Provider.GetLtsVersions() | Should -Be @(17, 21)
        }
    }

    Context "Invalid versions" {

        BeforeAll {
            $VersionsUri = New-TestFile -Name "wrong_versions.json" -Content '{ "available_releases": [21], "none": [] }'
            function New-VersionsProvider($Available, $Lts) {
                New-TestProvider -Name "Versions" -Definition @{
                    architectures = @{ x64 = "x64" }
                    versions      = @{ uri = $VersionsUri; available = $Available; lts = $Lts }
                    package       = @{ name = "jdk"; link = "https://example.test/jdk.zip"; checksumUri = "https://example.test/jdk.sha256" }
                }
            }
        }

        It "Names the field missing from the response" {
            $Provider = New-VersionsProvider -Available "releases" -Lts "lts_releases"
            { $Provider.GetAvailableVersions() } | Should -Throw '*Versions returned no field "releases"*versions.available*'
            { $Provider.GetLtsVersions() } | Should -Throw '*Versions returned no field "lts_releases"*versions.lts*'
        }

        It "Rejects an empty list of available versions, but not of LTS versions" {
            foreach ($Empty in "none", @()) {
                $Provider = New-VersionsProvider -Available $Empty -Lts $Empty
                { $Provider.GetAvailableVersions() } | Should -Throw "*no available version*"
                $Provider.GetLtsVersions() | Should -BeNullOrEmpty
            }
        }
    }

    Context "Invalid provider file" {

        It "Lists the missing fields" {
            { New-TestProvider -Name "Invalid" -Definition @{ architectures = @{ x64 = "x64" }; versions = @{ available = "all"; lts = @(21) }; package = @{ name = "jdk" } } } |
                Should -Throw '*"package.link" is missing*"versions.uri" is missing*'
        }

        It "Rejects a file that is not JSON" {
            $Path = Join-Path -Path $TestDrive -ChildPath "NotJson.json"
            Set-Content -Path $Path -Value "not json"
            { [JavaProvider]::new($Path) } | Should -Throw "*not valid JSON*"
        }
    }
}
