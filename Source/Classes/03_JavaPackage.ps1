class JavaPackage {
    [string] $Name
    [string] $Uri
    [string] $Checksum  # SHA256 of the archive

    JavaPackage([string] $Name, [string] $Uri, [string] $Checksum) {
        [JavaPackage]::AssertUri($Uri)
        if ($Checksum -notmatch "^[0-9A-Fa-f]{64}$") {
            throw "Checksum `"$Checksum`" of package `"$Name`" is not a SHA256 checksum."
        }
        $this.Name = $Name
        $this.Uri = $Uri
        $this.Checksum = $Checksum
    }

    static [void] AssertUri([string] $Uri) {

        <#
        .Description
        Refuse a URI other than HTTPS or a local file: plain HTTP lets the network replace both the archive and its checksum,
        and a remote file share (UNC) sends the Windows credentials of the user to that host.
        #>

        $ParsedUri = $null
        if (-not [System.Uri]::TryCreate($Uri, [System.UriKind]::Absolute, [ref] $ParsedUri) -or
            -not ($ParsedUri.Scheme -eq "https" -or ($ParsedUri.Scheme -eq "file" -and -not $ParsedUri.IsUnc))) {
            throw "URI `"$Uri`" is refused: only HTTPS and local file URIs are allowed."
        }
    }

    static [System.Net.WebClient] NewWebClient() {
        $WebClient = New-Object -TypeName System.Net.WebClient
        # Some servers refuse requests without a User-Agent
        $WebClient.Headers.Add("User-Agent", "MyJavaManager")
        $WebClient.Encoding = [System.Text.Encoding]::UTF8
        return $WebClient
    }

    [System.IO.FileSystemInfo] Download($DestinationDirectory) {

        <#
        .Description
        Download and expand a Java package (ZIP archive with a single top-level directory) to a destination directory.
        #>

        $TempGuid = New-Guid
        $TempDirectory = Join-Path -Path $env:TEMP -ChildPath "java_$TempGuid"

        $DownloadDestinationArchive = Join-Path -Path $TempDirectory -ChildPath "package.zip"
        $ExpandDirectory = Join-Path -Path $TempDirectory -ChildPath "expanded"

        try {
            # Create temporary directory
            New-Item -Path $TempDirectory -ItemType Directory | Out-Null
            Write-Debug -Message "Temporary directory created `"$TempDirectory`"."

            # Download archive
            [JavaPackage]::NewWebClient().DownloadFile($this.Uri, $DownloadDestinationArchive)
            Write-Debug -Message ("Java archive `"$DownloadDestinationArchive`" downloaded from `"{0}`"." -f $this.Uri)

            # Validate checksum
            if ((Get-FileHash -Path $DownloadDestinationArchive -Algorithm SHA256).Hash -eq $this.Checksum) {
                Write-Debug -Message "Downloaded file `"$DownloadDestinationArchive`" checksum matches the one of the provider."
            }
            else {
                throw "Downloaded file `"$DownloadDestinationArchive`" checksum does not match the one of the provider."
            }

            # Expand archive (ZipFile refuses entries that would be written outside the directory)
            Add-Type -AssemblyName System.IO.Compression.FileSystem
            [System.IO.Compression.ZipFile]::ExtractToDirectory($DownloadDestinationArchive, $ExpandDirectory)
            Write-Debug -Message "Java archive `"$DownloadDestinationArchive`" extracted to `"$ExpandDirectory`"."

            # The Java home is the single top-level directory of the archive, whatever its name
            $ExpandedItems = @(Get-ChildItem -Path $ExpandDirectory -Force)
            if ($ExpandedItems.Count -ne 1 -or -not $ExpandedItems[0].PSIsContainer) {
                throw "Java archive does not contain a single top-level directory."
            }
            $SourcePath = $ExpandedItems[0].FullName

            # Move to destination directory
            $DestinationPath = Join-Path -Path $DestinationDirectory -ChildPath $ExpandedItems[0].Name
            if (Test-Path -Path $DestinationPath) {
                throw "Package `"{0}`" already exists in destination directory `"{1}`"." -f $ExpandedItems[0].Name, $DestinationDirectory
            }
            $Item = Move-Item -Path $SourcePath -Destination $DestinationPath -Force -PassThru
            Write-Debug -Message "Java package `"$SourcePath`" moved to `"$DestinationPath`"."
        }
        catch {
            throw "Cannot download Java package: {0}" -f $_.Exception.Message
        }
        finally {
            Remove-Item -Path $TempDirectory -Recurse -Force
            Write-Debug -Message "Temporary directory removed `"$TempDirectory`"."
        }

        return $Item
    }
}
