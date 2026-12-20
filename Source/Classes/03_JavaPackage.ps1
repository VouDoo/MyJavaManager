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

    static [string] ResolveRedirect([string] $Uri, [string] $Location) {

        <#
        .Description
        Get the absolute URI of a redirect (Location header, possibly relative), and refuse it if it leaves HTTPS.
        #>

        $Target = [System.Uri]::new([System.Uri] $Uri, $Location)
        if ($Target.Scheme -ne "https") {
            throw "Redirect from `"$Uri`" to `"$Target`" is refused: only HTTPS is allowed."
        }
        return $Target.AbsoluteUri
    }

    static [System.Net.WebResponse] GetResponse([string] $Uri) {

        <#
        .Description
        Request a URI (HTTPS or local file). The caller must close the response.
        Redirects are followed here: .NET Framework (Windows PowerShell 5.1) would follow them to plain HTTP.
        #>

        [JavaPackage]::AssertUri($Uri)
        $CurrentUri = $Uri
        for ($Redirects = 0; $Redirects -le 10; $Redirects++) {
            $Request = [System.Net.WebRequest]::Create($CurrentUri)
            if ($Request -is [System.Net.HttpWebRequest]) {
                $Request.AllowAutoRedirect = $false
                # Some servers refuse requests without a User-Agent
                $Request.UserAgent = "MyJavaManager"
            }
            $Response = $Request.GetResponse()
            if ($Response -isnot [System.Net.HttpWebResponse] -or [int] $Response.StatusCode -notin 301, 302, 303, 307, 308) {
                return $Response
            }
            $Location = $Response.Headers["Location"]
            $Response.Close()
            $CurrentUri = [JavaPackage]::ResolveRedirect($CurrentUri, $Location)
        }
        throw "Too many redirects from `"$Uri`"."
    }

    static [string] DownloadString([string] $Uri) {
        # Not Invoke-RestMethod: same result on Windows PowerShell 5.1 and 7, and supports file:// (tests)
        $Response = [JavaPackage]::GetResponse($Uri)
        try {
            return [System.IO.StreamReader]::new($Response.GetResponseStream(), [System.Text.Encoding]::UTF8).ReadToEnd()
        }
        finally {
            $Response.Close()
        }
    }

    static [void] DownloadFile([string] $Uri, [string] $Path) {
        $Response = [JavaPackage]::GetResponse($Uri)
        try {
            $File = [System.IO.File]::Create($Path)
            try {
                $Stream = $Response.GetResponseStream()
                $Buffer = [byte[]]::new(1MB)
                $LastPercent = -1
                while (($Count = $Stream.Read($Buffer, 0, $Buffer.Length)) -gt 0) {
                    $File.Write($Buffer, 0, $Count)
                    if ($Response.ContentLength -le 0) { continue }
                    $Percent = [int] [System.Math]::Floor(100 * $File.Length / $Response.ContentLength)
                    # Only when the percentage changes: Write-Progress is slow on Windows PowerShell 5.1
                    if ($Percent -ne $LastPercent) {
                        Write-Progress -Activity "Downloading Java" -Status ("{0:N0} / {1:N0} MB" -f ($File.Length / 1MB), ($Response.ContentLength / 1MB)) -PercentComplete $Percent
                        $LastPercent = $Percent
                    }
                }
            }
            finally {
                Write-Progress -Activity "Downloading Java" -Completed
                $File.Dispose()
            }
        }
        finally {
            $Response.Close()
        }
    }

    static [void] AssertNotInstalled([string] $Path) {

        <#
        .Description
        Refuse to install a package in a directory that already exists, e.g. kept by Remove-JavaEntry.
        #>

        if (Test-Path -LiteralPath $Path) {
            throw "Directory `"$Path`" already exists. If it is not in the inventory, add it with Add-JavaEntry -Path `"$Path`" -CustomName <name>, or delete it to install the package again."
        }
    }

    [string] GetDirectoryName() {

        <#
        .Description
        Get the expected name of the top-level directory of the archive: the vendors that have an API name it after the package.
        #>

        return $this.Name -replace "\.zip$"
    }

    [System.IO.FileSystemInfo] Download([string] $DestinationDirectory, [string] $TempDirectory) {

        <#
        .Description
        Download and expand a Java package (ZIP archive with a single top-level directory) to a destination directory.
        The temporary directory must be on the same drive: Windows PowerShell 5.1 cannot move a directory to another one.
        #>

        # One directory for each download: several ones can run at the same time
        $DownloadDirectory = Join-Path -Path $TempDirectory -ChildPath (New-Guid)
        $DownloadDestinationArchive = Join-Path -Path $DownloadDirectory -ChildPath "package.zip"
        $ExpandDirectory = Join-Path -Path $DownloadDirectory -ChildPath "expanded"

        try {
            # Create temporary directory
            New-Item -Path $DownloadDirectory -ItemType Directory | Out-Null
            Write-Debug -Message "Temporary directory created `"$DownloadDirectory`"."

            # Fail before the download when possible
            [JavaPackage]::AssertNotInstalled((Join-Path -Path $DestinationDirectory -ChildPath $this.GetDirectoryName()))

            # Download archive
            [JavaPackage]::DownloadFile($this.Uri, $DownloadDestinationArchive)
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
            # Type found at run time: in a class, a type literal is resolved when the module is parsed, before Add-Type
            $ZipFile = "System.IO.Compression.ZipFile" -as [type]
            $ZipFile::ExtractToDirectory($DownloadDestinationArchive, $ExpandDirectory)
            Write-Debug -Message "Java archive `"$DownloadDestinationArchive`" extracted to `"$ExpandDirectory`"."

            # The Java home is the single top-level directory of the archive, whatever its name
            $ExpandedItems = @(Get-ChildItem -Path $ExpandDirectory -Force)
            if ($ExpandedItems.Count -ne 1 -or -not $ExpandedItems[0].PSIsContainer) {
                throw "Java archive does not contain a single top-level directory."
            }
            $SourcePath = $ExpandedItems[0].FullName
            if (-not (Test-JavaHomeDirectory -Path $SourcePath)) {
                throw "Java archive is not a Java home directory (no `"bin\java.exe`" in `"{0}`")." -f $ExpandedItems[0].Name
            }

            # Move to destination directory
            $DestinationPath = Join-Path -Path $DestinationDirectory -ChildPath $ExpandedItems[0].Name
            [JavaPackage]::AssertNotInstalled($DestinationPath)
            $Item = Move-Item -LiteralPath $SourcePath -Destination $DestinationPath -PassThru
            Write-Debug -Message "Java package `"$SourcePath`" moved to `"$DestinationPath`"."
        }
        catch {
            throw "Cannot download Java package: {0}" -f $_.Exception.Message
        }
        finally {
            try {
                # It does not exist when its creation failed
                if (Test-Path -LiteralPath $DownloadDirectory) {
                    Remove-Item -LiteralPath $DownloadDirectory -Recurse -Force -ErrorAction Stop
                    Write-Debug -Message "Temporary directory removed `"$DownloadDirectory`"."
                    if (-not (Get-ChildItem -LiteralPath $TempDirectory -Force)) { Remove-Item -LiteralPath $TempDirectory -ErrorAction Stop }
                }
            }
            catch {
                # Java may be installed anyway: do not fail, so that it is added to the inventory
                Write-Warning -Message ("Remove the temporary directory `"$DownloadDirectory`" manually. " + $_.Exception.Message)
            }
        }

        return $Item
    }
}
