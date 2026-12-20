function Install-Java {

    <#

    .SYNOPSIS
    Install a Java version.

    .DESCRIPTION
    Download and install a Java package from a provider (Adoptium by default) in ~\.myjavamanager\packages (or ~\.myjavamanager\exact for an exact version), and add it to the inventory file.
    If this update is already installed, nothing is downloaded.
    The package matches the architecture of the system (x64 or ARM64).

    .PARAMETER Version
    Version of Java to download: 21 for its latest update, or 21.0.2 for exactly this update, which Update-Java never replaces nor removes. For Java 8, write 8.0.392 for 8u392.
    Without it, select the version from a menu (or get the latest LTS version when the console cannot show a menu).

    .PARAMETER Provider
    Provider to download Java from: Adoptium or Zulu (built-in), or the name of a JSON file in ~\.myjavamanager\providers (a file named after a built-in provider replaces it).

    .INPUTS
    None. You cannot pipe objects to Install-Java.

    .OUTPUTS
    System.Void. None.

    .EXAMPLE
    PS> Install-Java 21

    Install the latest update of Java 21. Run Switch-JavaVersion 21 to use it.

    .EXAMPLE
    PS> Install-Java 21.0.2

    Install exactly this update, in ~\.myjavamanager\exact. Update-Java keeps it as it is.

    .EXAMPLE
    PS> Install-Java

    Select the version to install from a menu, or install the latest LTS (Long-Term Support) version when the console cannot show a menu.

    .EXAMPLE
    PS> Install-Java 21 -Provider Zulu

    Install Java 21 from Azul Zulu.

    .LINK
    https://github.com/VouDoo/MyJavaManager/blob/main/docs/cmdlet-help/Install-Java.md

    #>

    [OutputType([void])]
    [Alias("Invoke-DownloadJavaPackage")]  # Name of the command before 0.7.0
    [CmdletBinding(SupportsShouldProcess = $true)]
    param (
        [Parameter(
            Position = 0,
            HelpMessage = "Version of Java to download"
        )]
        [ArgumentCompleter({
                $WordToComplete = $args[2]
                $ProviderName = if ($args[4].Provider) { $args[4].Provider } else { "Adoptium" }
                # Completers may run outside the module scope: call the private function inside the module
                & (Get-Module -Name MyJavaManager | Select-Object -First 1) {
                    $JavaProvider = [JavaProvider]::new((Get-JavaProviderFile)[$args[0]])
                    if ($args[1] -match "^(\d+)\.") { $JavaProvider.GetAllPackages($Matches[1]).Version | Select-Object -Unique }
                    else { $JavaProvider.GetAvailableVersions() | Sort-Object -Descending }
                } $ProviderName $WordToComplete | Where-Object -FilterScript { "$_" -like "$WordToComplete*" }
            })]
        [string] $Version,

        [Parameter(
            HelpMessage = "Provider to download Java from"
        )]
        [ArgumentCompleter({
                $WordToComplete = $args[2]
                # Completers may run outside the module scope: call the private function inside the module
                $ProviderNames = & (Get-Module -Name MyJavaManager | Select-Object -First 1) { (Get-JavaProviderFile).Keys }
                $ProviderNames | Sort-Object | Where-Object -FilterScript { $_ -like "$WordToComplete*" }
            })]
        [string] $Provider = "Adoptium"
    )

    begin {
        $ErrorActionPreference = "Stop"
    }

    process {
        try {
            $ProviderFiles = Get-JavaProviderFile
            if (-not $ProviderFiles.ContainsKey($Provider)) {
                Write-Error -Message ("Java provider `"$Provider`" not found. Available providers: " + (($ProviderFiles.Keys | Sort-Object) -join ", ") +
                    ". To add a provider, put its JSON file in `"" + (Join-Path -Path $HOME -ChildPath ".myjavamanager\providers") + "`".")
            }
            $JavaProvider = [JavaProvider]::new($ProviderFiles[$Provider])
            $AvailableVersions = $JavaProvider.GetAvailableVersions()
            $LtsVersions = @($JavaProvider.GetLtsVersions() | Where-Object -FilterScript { $_ -in $AvailableVersions })
            $IsExact = $Version -match "^\d+\.\d+\.\d+(\.\d+)?$"
            # Apart from the packages that Update-Java replaces and removes
            $DestinationDirectory = Join-Path -Path $HOME -ChildPath $(if ($IsExact) { ".myjavamanager\exact" } else { ".myjavamanager\packages" })
            $OldDestinationDirectory = Join-Path -Path $HOME -ChildPath ".java_packages"  # Before 0.10.0
            # Vendors use the same directory names and Java versions: keep the packages of the other providers apart
            $IsDefaultProvider = $JavaProvider.Name -eq "Adoptium"
            if (-not $IsDefaultProvider) {
                $DestinationDirectory = Join-Path -Path $DestinationDirectory -ChildPath $JavaProvider.Name
                $OldDestinationDirectory = Join-Path -Path $OldDestinationDirectory -ChildPath $JavaProvider.Name
            }

            if ($Version) {
                if (-not $IsExact -and $Version -notmatch "^\d+$") {
                    Write-Error -Message "`"$Version`" is not valid: give a Java version such as 21 to install its latest update, or such as 21.0.2 (8.0.392 for 8u392) to install exactly this update."
                }
                $FeatureVersion = ($Version -split "\.")[0]
                if ($FeatureVersion -notin $AvailableVersions) {
                    Write-Error -Message ("Java version $FeatureVersion is not available. Available versions: {0}." -f ($AvailableVersions -join ", "))
                }
            }
            else {
                if (Test-InteractiveConsole) {
                    # Newest first, with a mark on LTS (Long-Term Support) versions, e.g. "21 (LTS)"
                    $MenuItems = $AvailableVersions | Sort-Object -Descending | ForEach-Object -Process {
                        if ($_ -in $LtsVersions) { "$_ (LTS)" } else { "$_" }
                    }
                    $SelectedItem = Use-InteractiveSelectionMenu -Items $MenuItems -Header "Select Java version:"
                    if (-not $SelectedItem) { return }
                    $Version = ($SelectedItem -split " ")[0]
                }
                else {
                    # Latest LTS version, or latest version if the provider has no LTS version
                    $Version = ($LtsVersions | Measure-Object -Maximum).Maximum
                    if (-not $Version) { $Version = ($AvailableVersions | Measure-Object -Maximum).Maximum }
                }
            }

            if ($IsExact) {
                $Version = $Version -replace "^(\d+\.\d+\.\d+)\.0$", '$1'  # 21.0.2.0 is 21.0.2
                $Updates = @($JavaProvider.GetAllPackages($FeatureVersion))
                $Update = $Updates | Where-Object -Property Version -EQ $Version | Select-Object -First 1
                if (-not $Update) {
                    Write-Error -Message ("Java version $Version is not available. Available updates of Java ${FeatureVersion}: {0}." -f (($Updates.Version | Select-Object -Unique) -join ", "))
                }
                $Package = [JavaPackage]::new($Update.Name, $Update.Link, $Update.Checksum)
                $Directories = @(Join-Path -Path $DestinationDirectory -ChildPath $Package.GetDirectoryName())
                $ExactName = "jdk-$Version-exact"
                if (-not $IsDefaultProvider) { $ExactName = "$($JavaProvider.Name)-$ExactName" }
            }
            else {
                $Package = $JavaProvider.GetPackage($Version)
                $Directories = $DestinationDirectory, $OldDestinationDirectory | Join-Path -ChildPath $Package.GetDirectoryName()
            }
            # Also by name: the directory of some packages does not have the name that the provider gives
            $InstalledEntry = Get-JavaEntry | Where-Object -FilterScript { ($_.Path -in $Directories -or ($IsExact -and $_.Name -eq $ExactName)) -and (Test-JavaHomeDirectory -Path $_.Path) } | Select-Object -First 1
            if ($InstalledEntry) {
                $Installed = if ($IsExact) { "Java $Version" } else { "The latest update of Java $Version" }
                Write-Information -MessageData "$Installed is already installed: Java entry `"$($InstalledEntry.Name)`"."
                return
            }
            [JavaPackage]::AssertNotInstalled($Directories[-1])

            if ($PSCmdlet.ShouldProcess($DestinationDirectory, ("Download and install Java package '{0}' to directory" -f $Package.Name))) {
                if (-not (Test-Path -Path $DestinationDirectory -PathType Container)) {
                    New-Item -Path $DestinationDirectory -ItemType Directory -Confirm:$false | Out-Null
                }

                Write-Information -MessageData ("Downloading Java package `"" + $Package.Name + "`" from `"" + $Package.Uri + "`" (provider file `"" + $JavaProvider.Path + "`")...")
                $ConfirmPreference = "None"  # Already asked above
                $PackageObject = $Package.Download($DestinationDirectory, (Join-Path -Path $HOME -ChildPath ".myjavamanager\temp"))
                $PackagePath = $PackageObject.FullName
                Write-Information -MessageData "Java package installed in `"$PackagePath`"."

                if ((Get-JavaEntry).Path -contains $PackagePath) {
                    Write-Information -MessageData "It was already in the inventory."  # Its directory had been removed
                    return
                }

                try {
                    $EntryParams = @{ Path = $PackagePath }
                    if ($IsExact) {
                        $EntryParams.CustomName = $ExactName
                    }
                    elseif (-not $IsDefaultProvider) {
                        $EntryParams.CustomName = "{0}-{1}" -f $JavaProvider.Name, (Get-JavaVersion -Path $PackagePath)
                    }
                    Add-JavaEntry @EntryParams
                }
                catch {
                    Write-Error -Message ("Cannot add Java entry to the inventory file: " + $_.Exception.Message +
                        " The package stays installed: add it with Add-JavaEntry -Path `"$PackagePath`" -CustomName <name>.")
                }

                if ($IsExact) {
                    $Message = "Update-Java will not change it."
                    if ($Version -ne $Updates[0].Version) { $Message += " The latest update, $($Updates[0].Version), has fixes that Java $Version does not have." }
                    Write-Information -MessageData $Message
                }
            }
        }
        catch {
            Write-CommandError -Cmdlet $PSCmdlet -ErrorRecord $_
        }
    }
}
