function Invoke-DownloadJavaPackage {

    <#

    .SYNOPSIS
    Download a Java package.

    .DESCRIPTION
    Download and install a Java package from a provider (Adoptium by default) and add an associated entry to the inventory file.
The package matches the architecture of the system (x64 or ARM64).

    .PARAMETER Version
    Version of Java to download.

    .PARAMETER Provider
    Provider to download Java from: Adoptium or Zulu (built-in), or the name of a JSON file in ~\.java_packages\providers (a file named after a built-in provider replaces it).

    .INPUTS
    None. You cannot pipe objects to Invoke-DownloadJavaPackage.

    .OUTPUTS
    System.Void. None.

    .EXAMPLE
    PS> Invoke-DownloadJavaPackage

    If in interactive PowerShell session, select a version of Java using menu.
    Else, pick the latest LTS (Long-Term Support) version of Java.
    Download and install the Java package in the .java_package folder.

    .EXAMPLE
    PS> Invoke-DownloadJavaPackage -Version 11

    Download and install Java 11 in the .java_package folder.

    .EXAMPLE
    PS> Invoke-DownloadJavaPackage -Version 21 -Provider Adoptium

    Download and install Java 21 from Adoptium in the .java_package folder.

    #>

    [Diagnostics.CodeAnalysis.SuppressMessageAttribute("PSUseApprovedVerbs", "", Scope = "Function", Target = "*")]
    [OutputType([void])]
    [CmdletBinding(SupportsShouldProcess = $true)]
    param (
        [Parameter(
            Position = 0,
            HelpMessage = "Version of Java to download"
        )]
        [int] $Version,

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
        $InformationPreference = "Continue"
        $ErrorActionPreference = "Stop"
        $ProviderFiles = Get-JavaProviderFile
        if (-not $ProviderFiles.ContainsKey($Provider)) {
            Write-Error -Message ("Java provider `"$Provider`" not found. Available providers: " + (($ProviderFiles.Keys | Sort-Object) -join ", ") +
                ". To add a provider, put its JSON file in `"" + (Join-Path -Path $HOME -ChildPath ".java_packages\providers") + "`".")
        }
        $JavaProvider = New-Object -TypeName JavaProvider -ArgumentList $ProviderFiles[$Provider]
        $AvailableVersions = $JavaProvider.GetAvailableVersions()
        $LtsVersions = @($JavaProvider.GetLtsVersions() | Where-Object -FilterScript { $_ -in $AvailableVersions })
        $DestinationDirectory = Join-Path -Path $HOME -ChildPath ".java_packages"
        # Vendors use the same directory names and Java versions: keep the packages of the other providers apart
        $IsDefaultProvider = $JavaProvider.Name -eq "Adoptium"
        if (-not $IsDefaultProvider) {
            $DestinationDirectory = Join-Path -Path $DestinationDirectory -ChildPath $JavaProvider.Name
        }
    }

    process {
        if ($Version) {
            if ($Version -notin $AvailableVersions) {
                Write-Error -Message ("Java version $Version is not available. Available versions: {0}." -f ($AvailableVersions -join ", "))
            }
        }
        else {
            if ([Environment]::UserInteractive) {
                # Mark LTS (Long-Term Support) versions in the menu, e.g. "21 (LTS)"
                $MenuItems = $AvailableVersions | ForEach-Object -Process {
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

        $Package = $JavaProvider.GetPackage($Version)

        if ($PSCmdlet.ShouldProcess($DestinationDirectory, ("Download and install Java package '{0}' to directory" -f $Package.Name))) {
            if (-not (Test-Path -Path $DestinationDirectory -PathType Container)) {
                New-Item -Path $DestinationDirectory -ItemType Directory | Out-Null
            }

            Write-Information -MessageData ("Downloading Java package `"" + $Package.Name + "`" from `"" + $Package.Uri + "`" (provider file `"" + $JavaProvider.Path + "`")...")
            $PackageObject = $Package.Download($DestinationDirectory)
            $PackagePath = $PackageObject.FullName
            Write-Information -MessageData "Java package installed in `"$PackagePath`"."

            try {
                $EntryParams = @{ Path = $PackagePath }
                if (-not $IsDefaultProvider) {
                    $EntryParams.CustomName = "{0}-{1}" -f $JavaProvider.Name, (Get-JavaVersion -Path $PackagePath)
                }
                Add-JavaEntry @EntryParams
            }
            catch {
                Write-Error -Message ("Cannot add Java entry to the inventory file: " + $_.Exception.Message +
                    " The package stays installed: add it with Add-JavaEntry -Path `"$PackagePath`" -CustomName <name>.")
            }
        }
    }
}
