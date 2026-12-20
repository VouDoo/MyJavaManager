class JavaProvider {

    <#
    Provider that Install-Java downloads Java from, described by a JSON file
    (format documented in docs/providers.md).
    The provider name is the file name without extension.
    #>

    [string] $Name
    [string] $Path
    hidden [object] $Definition

    JavaProvider([string] $Path) {
        $this.Path = $Path
        $this.Name = [System.IO.Path]::GetFileNameWithoutExtension($Path)
        try {
            $this.Definition = Get-Content -Path $Path -Raw -Encoding UTF8 -ErrorAction Stop | ConvertFrom-Json
        }
        catch {
            throw ("Provider file `"$Path`" cannot be read or is not valid JSON: " + $_.Exception.Message)
        }

        $Errors = @()
        foreach ($Field in "architectures", "versions.available", "versions.lts", "package.name", "package.link") {
            if ($null -eq [JavaProvider]::GetField($this.Definition, $Field)) {
                $Errors += "`"$Field`" is missing"
            }
        }
        $Versions = $this.Definition.versions
        if (-not $Versions.uri -and ($Versions.available -is [string] -or ($Versions.lts -is [string] -and -not $Versions.ltsUri))) {
            $Errors += "`"versions.uri`" is missing (needed when versions are read from an API)"
        }
        $Package = $this.Definition.package
        if (-not $Package.checksum -and -not $Package.checksumUri) {
            $Errors += "`"package.checksum`" or `"package.checksumUri`" is missing"
        }
        if ($Package.checksum -and -not $Package.uri) {
            $Errors += "`"package.uri`" is missing (needed by `"package.checksum`")"
        }
        if ($this.Definition.allPackages) {
            foreach ($Field in "uri", "version", "name", "link", "checksum") {
                if (-not $this.Definition.allPackages.$Field) {
                    $Errors += "`"allPackages.$Field`" is missing"
                }
            }
        }
        if ($Errors) {
            throw ("Provider file `"$Path`" is invalid: " + ($Errors -join "; ") + ".")
        }
    }

    [int[]] GetAvailableVersions() {

        <#
        .Description
        Get the feature versions of Java the provider has a package of.
        #>

        $Versions = $this.GetVersions("available")
        if ($Versions.Count -eq 0) {
            throw "Provider $($this.Name) has no available version (`"versions.available`" is empty)."
        }
        return $Versions
    }

    [int[]] GetLtsVersions() {

        <#
        .Description
        Get the LTS (Long-Term Support) feature versions of Java the provider has a package of.
        #>

        return $this.GetVersions("lts")
    }

    [JavaPackage] GetPackage([int] $FeatureVersion) {

        <#
        .Description
        Get the latest Windows JDK package of a Java feature version, for the architecture of the system.
        #>

        return $this.GetPackage($FeatureVersion, [JavaProvider]::GetSystemArchitecture())
    }

    [JavaPackage] GetPackage([int] $FeatureVersion, [string] $SystemArchitecture) {

        <#
        .Description
        Get the latest Windows JDK package of a Java feature version, for an architecture (x64 or ARM64).
        #>

        $Architecture = $this.GetArchitecture($SystemArchitecture)
        $Package = $this.Definition.package
        $Asset = $null

        if ($Package.uri) {
            # Package read from an API: the first item of the response matching the filter
            $Uri = [JavaProvider]::Expand($Package.uri, $FeatureVersion, $Architecture)
            $Items = [JavaPackage]::DownloadString($Uri) | ConvertFrom-Json
            foreach ($Item in $Items) {
                $Matching = $true
                foreach ($Filter in $Package.filter.PSObject.Properties) {
                    $Expected = [JavaProvider]::Expand($Filter.Value, $FeatureVersion, $Architecture)
                    if ("$([JavaProvider]::GetField($Item, $Filter.Name))" -ne $Expected) {
                        $Matching = $false
                        break
                    }
                }
                if ($Matching) {
                    $Asset = $Item
                    break
                }
            }
            if (-not $Asset) {
                throw "No Windows $SystemArchitecture JDK package is available from $($this.Name) for Java $FeatureVersion."
            }
            $PackageName = [JavaProvider]::GetField($Asset, $Package.name)
            $Link = [JavaProvider]::GetField($Asset, $Package.link)
        }
        else {
            # Package at a known address: name and link are templates
            $PackageName = [JavaProvider]::Expand($Package.name, $FeatureVersion, $Architecture)
            $Link = [JavaProvider]::Expand($Package.link, $FeatureVersion, $Architecture)
        }

        if ($Package.checksum) {
            $Checksum = [JavaProvider]::GetField($Asset, $Package.checksum)
        }
        else {
            # Checksum file, e.g. "<sha256>" or "<sha256>  <file name>"
            $ChecksumUri = [JavaProvider]::Expand($Package.checksumUri, $FeatureVersion, $Architecture)
            $Checksum = ([JavaPackage]::DownloadString($ChecksumUri).Trim() -split "\s+")[0]
        }

        if (-not $PackageName -or -not $Link -or -not $Checksum) {
            throw "Provider $($this.Name) returned an incomplete package for Java $FeatureVersion (name, link or checksum is missing)."
        }
        return [JavaPackage]::new($PackageName, $Link, $Checksum)
    }

    [object[]] GetAllPackages([int] $FeatureVersion) {

        <#
        .Description
        Get the Windows JDK packages of all the updates of a Java feature version, for the architecture of the system. The latest update is first.
        Each one has a version with three numbers, or four when the last one is not 0: 21.0.2, 21.0.13.1.
        #>

        $AllPackages = $this.Definition.allPackages
        if (-not $AllPackages) {
            throw "Provider $($this.Name) has no list of updates to choose from: give only the first number of the Java version, e.g. $FeatureVersion."
        }
        $Architecture = $this.GetArchitecture([JavaProvider]::GetSystemArchitecture())
        $Order = 0
        $Packages = foreach ($Item in [JavaProvider]::FetchPages([JavaProvider]::Expand($AllPackages.uri, $FeatureVersion, $Architecture))) {
            # A missing number is 0
            $Numbers = [int[]] @($AllPackages.version | ForEach-Object -Process { [JavaProvider]::GetField($Item, $_) }) + 0, 0, 0, 0
            [pscustomobject]@{
                Version  = $Numbers[0..3] -join "." -replace "\.0$"
                Name     = [JavaProvider]::GetField($Item, $AllPackages.name)
                Link     = [JavaProvider]::GetField($Item, $AllPackages.link)
                Checksum = [JavaProvider]::GetField($Item, $AllPackages.checksum)
                Order    = ($Order++)
            }
        }
        # Same version built again: keep the order of the provider (Sort-Object alone does not keep it in Windows PowerShell 5.1)
        return $Packages | Where-Object -FilterScript { $_.Name -and $_.Link -and $_.Checksum } |
            Sort-Object -Property @{ Expression = { [version] $_.Version }; Descending = $true }, Order
    }

    hidden [string] GetArchitecture([string] $SystemArchitecture) {
        # Name that the provider gives to the architecture of the system
        $Architecture = $this.Definition.architectures.$SystemArchitecture
        if (-not $Architecture) {
            throw "Provider $($this.Name) has no package for $SystemArchitecture systems."
        }
        return $Architecture
    }

    hidden [int[]] GetVersions([string] $Kind) {
        $Versions = $this.Definition.versions.$Kind
        if ($Versions -is [string]) {
            # Field of the response of the versions API, or of each item when the response is a list
            $Field = $Versions
            $Uri = $this.Definition.versions.uri
            if ($Kind -eq "lts" -and $this.Definition.versions.ltsUri) {
                $Uri = $this.Definition.versions.ltsUri
            }
            $Architecture = $this.GetArchitecture([JavaProvider]::GetSystemArchitecture())
            $Response = [JavaProvider]::FetchPages($Uri.Replace("{arch}", $Architecture))
            $Versions = foreach ($Item in $Response) {
                $Value = [JavaProvider]::GetField($Item, $Field)
                if ($null -eq $Value) {
                    throw "Provider $($this.Name) returned no field `"$Field`" (set in `"versions.$Kind`")."
                }
                $Value
            }
            $Versions = [int[]] @($Versions) | Sort-Object -Unique
        }
        return $Versions
    }

    static [string] GetSystemArchitecture() {

        <#
        .Description
        Get the architecture of the system: x64 or ARM64.
        #>

        # Read from the Machine scope to get the architecture of the system,
        # even when PowerShell runs as an x64 process on an ARM64 system (emulation).
        $ProcessorArchitecture = [System.Environment]::GetEnvironmentVariable("PROCESSOR_ARCHITECTURE", [System.EnvironmentVariableTarget]::Machine)
        if ($ProcessorArchitecture -eq "ARM64") {
            return "ARM64"
        }
        return "x64"
    }

    hidden static [object] GetField([object] $Object, [string] $FieldPath) {
        # Field path with dots, e.g. "binary.package.link", or "java_version.0" for the first item of a list
        foreach ($Segment in $FieldPath -split "\.") {
            if ($null -eq $Object) {
                return $null
            }
            # Not "$Object = if ...": it would turn an empty list into $null
            if ($Object -is [array] -and $Segment -match "^\d+$") {
                $Object = $Object[[int] $Segment]
            }
            else {
                $Object = $Object.$Segment
            }
        }
        return $Object
    }

    hidden static [string] Expand([string] $Template, [int] $FeatureVersion, [string] $Architecture) {
        return $Template.Replace("{version}", "$FeatureVersion").Replace("{arch}", $Architecture)
    }

    hidden static [object[]] FetchPages([string] $Uri) {
        # Items of all the pages of a JSON response: the Link header gives the URI of the next page
        $Items = while ($Uri) {
            $Response = [JavaPackage]::GetResponse($Uri)
            try {
                # Parentheses: Windows PowerShell 5.1 would return a JSON list as a single item
                ([System.IO.StreamReader]::new($Response.GetResponseStream(), [System.Text.Encoding]::UTF8).ReadToEnd() | ConvertFrom-Json)
                $Uri = [regex]::Match($Response.Headers["Link"], '<([^>]+)>;\s*rel="next"').Groups[1].Value
            }
            finally {
                $Response.Close()
            }
        }
        return $Items
    }
}
