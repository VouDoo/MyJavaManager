class JavaProvider {

    <#
    Provider that Invoke-DownloadJavaPackage downloads Java from, described by a JSON file
    (format documented in the README, "Add a provider" section).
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
        if (($Versions.available -is [string] -or $Versions.lts -is [string]) -and -not $Versions.uri) {
            $Errors += "`"versions.uri`" is missing (needed when versions are read from an API)"
        }
        $Package = $this.Definition.package
        if (-not $Package.checksum -and -not $Package.checksumUri) {
            $Errors += "`"package.checksum`" or `"package.checksumUri`" is missing"
        }
        if ($Package.checksum -and -not $Package.uri) {
            $Errors += "`"package.uri`" is missing (needed by `"package.checksum`")"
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

        $Architecture = $this.Definition.architectures.$SystemArchitecture
        if (-not $Architecture) {
            throw "Provider $($this.Name) has no package for $SystemArchitecture systems."
        }
        $Package = $this.Definition.package
        $Asset = $null

        if ($Package.uri) {
            # Package read from an API: the first item of the response matching the filter
            $Uri = [JavaProvider]::Expand($Package.uri, $FeatureVersion, $Architecture)
            $Items = [JavaProvider]::Fetch($Uri) | ConvertFrom-Json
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
            $Checksum = ([JavaProvider]::Fetch($ChecksumUri).Trim() -split "\s+")[0]
        }

        if (-not $PackageName -or -not $Link -or -not $Checksum) {
            throw "Provider $($this.Name) returned an incomplete package for Java $FeatureVersion (name, link or checksum is missing)."
        }
        return [JavaPackage]::new($PackageName, $Link, $Checksum)
    }

    hidden [int[]] GetVersions([string] $Kind) {
        $Versions = $this.Definition.versions.$Kind
        if ($Versions -is [string]) {
            # Field of the response of the versions API
            $Response = [JavaProvider]::Fetch($this.Definition.versions.uri) | ConvertFrom-Json
            $Field = $Versions
            $Versions = [JavaProvider]::GetField($Response, $Field)
            if ($null -eq $Versions) {
                throw "Provider $($this.Name) returned no field `"$Field`" (set in `"versions.$Kind`")."
            }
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
        # Field path with dots, e.g. "binary.package.link"
        foreach ($Segment in $FieldPath -split "\.") {
            if ($null -eq $Object) {
                return $null
            }
            $Object = $Object.$Segment
        }
        return $Object
    }

    hidden static [string] Expand([string] $Template, [int] $FeatureVersion, [string] $Architecture) {
        return $Template.Replace("{version}", "$FeatureVersion").Replace("{arch}", $Architecture)
    }

    hidden static [string] Fetch([string] $Uri) {
        # Not Invoke-RestMethod: same result on Windows PowerShell 5.1 and 7, and supports file:// (tests)
        return [JavaPackage]::DownloadString($Uri)
    }
}
