function Update-Java {

    <#

    .SYNOPSIS
    Update the installed Java versions.

    .DESCRIPTION
    Install the latest update of each Java version of the inventory that was installed with Install-Java, from the same provider.
    For example, Java 21.0.9 is updated to the latest Java 21, but never to Java 25.
    If the previous update is the JAVA_HOME of the user or of the current console, the new one replaces it. The JAVA_HOME of the machine is not changed.
    Providers without an API (no "package.uri" in their JSON file) are skipped: their latest update is not known before the download.

    .PARAMETER RemoveOld
    Also remove the previous updates: their Java entries and their directories.

    .INPUTS
    None. You cannot pipe objects to Update-Java.

    .OUTPUTS
    System.Void. None.

    .EXAMPLE
    PS> Update-Java

    Install the latest update of the installed Java versions, and keep the previous ones.

    .EXAMPLE
    PS> Update-Java -RemoveOld

    Install the latest update of the installed Java versions, and remove the previous ones.

    #>

    [OutputType([void])]
    [CmdletBinding(SupportsShouldProcess = $true)]
    param (
        [Parameter(
            HelpMessage = "Also remove the previous updates"
        )]
        [switch] $RemoveOld
    )

    begin {
        $ErrorActionPreference = "Stop"
    }

    process {
        try {
            $PackagesDirectory = Join-Path -Path $HOME -ChildPath ".myjavamanager\packages"
            $PackagesDirectories = $PackagesDirectory, (Join-Path -Path $HOME -ChildPath ".java_packages")  # The second one before 0.10.0
            $ProviderFiles = Get-JavaProviderFile

            # Install-Java uses the packages directory for Adoptium, and its subdirectory <provider> for the others
            $Installed = Get-JavaEntry | Where-Object -FilterScript { Test-JavaHomeDirectory -Path $_.Path } | ForEach-Object -Process {
                $Directory = Split-Path -Path $_.Path -Parent
                $Provider = if ($Directory -in $PackagesDirectories) { "Adoptium" }
                elseif ((Split-Path -Path $Directory -Parent) -in $PackagesDirectories) { Split-Path -Path $Directory -Leaf }

                if ($Provider -and $ProviderFiles.ContainsKey($Provider)) {
                    [pscustomobject]@{
                        Name     = $_.Name
                        Path     = $_.Path
                        Provider = $Provider
                        Version  = ([version] ((Get-JavaVersion -Path $_.Path) -replace "^\w+-")).Major
                    }
                }
            }

            foreach ($Group in $Installed | Group-Object -Property Provider, Version) {
                $Provider = $Group.Group[0].Provider
                $Version = $Group.Group[0].Version
                try {
                    $JavaProvider = New-Object -TypeName JavaProvider -ArgumentList $ProviderFiles[$Provider]
                    if (-not $JavaProvider.Definition.package.uri) {
                        Write-Warning -Message "Java $Version from $Provider is skipped: this provider does not tell its latest update. Use Install-Java to install it."
                        continue
                    }

                    $Package = $JavaProvider.GetPackage($Version)
                    $Directory = if ($Provider -eq "Adoptium") { $PackagesDirectory } else { Join-Path -Path $PackagesDirectory -ChildPath $Provider }
                    $Path = Join-Path -Path $Directory -ChildPath $Package.GetDirectoryName()
                    # Compare the names only: the latest update may be in the directory used before 0.10.0
                    $OldEntries = @($Group.Group | Where-Object -FilterScript { (Split-Path -Path $_.Path -Leaf) -ne $Package.GetDirectoryName() })

                    if ($OldEntries.Count -lt $Group.Count) {
                        Write-Information -MessageData "Java $Version from $Provider is up to date."
                    }
                    elseif (Test-Path -Path $Path) {
                        # Do not go on to -RemoveOld: no entry would be left for this Java version
                        Write-Warning -Message "Java $Version from $Provider is skipped: directory `"$Path`" exists, but has no valid entry in the inventory. Add it with Add-JavaEntry -CustomName <name>, or remove it."
                        continue
                    }
                    elseif ($PSCmdlet.ShouldProcess("Java $Version from $Provider", "Update to '$($Package.Name)'")) {
                        Install-Java -Version $Version -Provider $Provider

                        $SessionJavaHome = $env:JAVA_HOME
                        if ([System.Environment]::GetEnvironmentVariable("JAVA_HOME", [System.EnvironmentVariableTarget]::User) -in $OldEntries.Path) {
                            Switch-JavaVersion -Path $Path -Target User
                            # The console may use another Java version, e.g. the one of a project: keep it
                            if ($SessionJavaHome -and $SessionJavaHome -notin $OldEntries.Path -and (Test-JavaHomeDirectory -Path $SessionJavaHome)) {
                                Switch-JavaVersion -Path $SessionJavaHome -Target Process
                            }
                        }
                        elseif ($SessionJavaHome -in $OldEntries.Path) {
                            Switch-JavaVersion -Path $Path -Target Process
                        }

                        # Same Java versions for the automatic switch: they are not a choice of the user
                        if ($SessionJavaHome -eq $script:AutoSwitchLastJavaHome) { $script:AutoSwitchLastJavaHome = $env:JAVA_HOME }
                        if ($script:AutoSwitchJavaHome -in $OldEntries.Path) { $script:AutoSwitchJavaHome = $Path }
                    }
                    else { continue }

                    if ($RemoveOld) {
                        $OldEntries | ForEach-Object -Process { Remove-JavaEntry -Name $_.Name -RemoveDirectory }
                    }
                }
                catch {
                    Write-Warning -Message ("Cannot update Java $Version from ${Provider}: " + $_.Exception.Message)
                }
            }
        }
        catch {
            Write-CommandError -Cmdlet $PSCmdlet -ErrorRecord $_
        }
    }
}
