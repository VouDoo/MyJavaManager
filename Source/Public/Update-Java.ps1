function Update-Java {

    <#

    .SYNOPSIS
    Update the installed Java versions.

    .DESCRIPTION
    Install the latest update of each Java version of the inventory that was installed with Install-Java, from the same provider.
    For example, Java 21.0.9 is updated to the latest Java 21, but never to Java 25.
    The Java versions installed with an exact version, e.g. Install-Java 21.0.2, are never replaced nor removed.
    If the previous update is the JAVA_HOME of the user or of the current console, the new one replaces it. The JAVA_HOME of the machine is not changed.
    Providers without an API (no "package.uri" in their JSON file) are skipped: their latest update is not known before the download.

    .PARAMETER RemoveOld
    Also remove the previous updates: their Java entries and their directories.

    .PARAMETER Version
    Versions of Java to update, such as 21. Without it, all of them are updated.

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

    .EXAMPLE
    PS> Update-Java -Version 21

    Install the latest update of Java 21 only.

    .LINK
    https://github.com/VouDoo/MyJavaManager/blob/main/docs/cmdlet-help/Update-Java.md

    #>

    [OutputType([void])]
    [CmdletBinding(SupportsShouldProcess = $true)]
    param (
        [Parameter(
            HelpMessage = "Also remove the previous updates"
        )]
        [switch] $RemoveOld,

        [Parameter(
            HelpMessage = "Versions of Java to update"
        )]
        [int[]] $Version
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
            $Installed = Get-JavaEntry | ForEach-Object -Process {
                if (-not (Test-JavaHomeDirectory -Path $_.Path)) {
                    Write-Warning -Message "Java entry `"$($_.Name)`" is skipped: `"$($_.Path)`" is no longer a Java home directory. Remove it with Remove-JavaEntry `"$($_.Name)`"."
                    return
                }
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

            if ($Version) { $Installed = $Installed | Where-Object -Property Version -In $Version }
            if (-not $Installed) {
                Write-Information -MessageData "There is nothing to update: no such Java version was installed with Install-Java. Exact versions, such as 21.0.2, are never updated."
            }

            foreach ($Group in $Installed | Group-Object -Property Provider, Version) {
                $Provider = $Group.Group[0].Provider
                $FeatureVersion = $Group.Group[0].Version
                try {
                    $JavaProvider = New-Object -TypeName JavaProvider -ArgumentList $ProviderFiles[$Provider]
                    if (-not $JavaProvider.Definition.package.uri) {
                        Write-Warning -Message "Java $FeatureVersion from $Provider is skipped: this provider does not tell its latest update. Use Install-Java to install it."
                        continue
                    }

                    $Package = $JavaProvider.GetPackage($FeatureVersion)
                    $Directory = if ($Provider -eq "Adoptium") { $PackagesDirectory } else { Join-Path -Path $PackagesDirectory -ChildPath $Provider }
                    $Path = Join-Path -Path $Directory -ChildPath $Package.GetDirectoryName()
                    # Compare the names only: the latest update may be in the directory used before 0.10.0
                    $OldEntries = @($Group.Group | Where-Object -FilterScript { (Split-Path -Path $_.Path -Leaf) -ne $Package.GetDirectoryName() })

                    $NewerEntry = $OldEntries | Where-Object -FilterScript {
                        Test-NewerJavaPackage -Name (Split-Path -Path $_.Path -Leaf) -OtherName $Package.GetDirectoryName()
                    } | Select-Object -First 1

                    if ($NewerEntry) {
                        Write-Information -MessageData "Java $FeatureVersion from $Provider is skipped: Java entry `"$($NewerEntry.Name)`" is newer than the latest update of the provider."
                        continue
                    }
                    elseif ($OldEntries.Count -lt $Group.Count) {
                        Write-Information -MessageData "Java $FeatureVersion from $Provider is up to date."
                    }
                    elseif (Test-Path -Path $Path) {
                        # Do not go on to -RemoveOld: no entry would be left for this Java version
                        Write-Warning -Message "Java $FeatureVersion from $Provider is skipped: directory `"$Path`" exists, but has no valid entry in the inventory. Add it with Add-JavaEntry -CustomName <name>, or remove it."
                        continue
                    }
                    elseif ($PSCmdlet.ShouldProcess("Java $FeatureVersion from $Provider", "Update to '$($Package.Name)'")) {
                        Install-Java -Version $FeatureVersion -Provider $Provider -Confirm:$false

                        $SessionJavaHome = $env:JAVA_HOME
                        if ([System.Environment]::GetEnvironmentVariable("JAVA_HOME", [System.EnvironmentVariableTarget]::User) -in $OldEntries.Path) {
                            Switch-JavaVersion -Path $Path -Target User -Confirm:$false
                            # The console may use another Java version, e.g. the one of a project: keep it
                            if ($SessionJavaHome -and $SessionJavaHome -notin $OldEntries.Path -and (Test-JavaHomeDirectory -Path $SessionJavaHome)) {
                                Switch-JavaVersion -Path $SessionJavaHome -Target Process -Confirm:$false
                            }
                        }
                        elseif ($SessionJavaHome -in $OldEntries.Path) {
                            Switch-JavaVersion -Path $Path -Target Process -Confirm:$false
                        }

                        # Same Java versions for the automatic switch: they are not a choice of the user
                        if ($SessionJavaHome -eq $script:AutoSwitchLastJavaHome) { $script:AutoSwitchLastJavaHome = $env:JAVA_HOME }
                        if ($script:AutoSwitchJavaHome -in $OldEntries.Path) { $script:AutoSwitchJavaHome = $Path }
                    }
                    else { continue }

                    if ($RemoveOld) {
                        $OldEntries | ForEach-Object -Process { Remove-JavaEntry -Name $_.Name -RemoveDirectory -Confirm:$false }
                    }
                }
                catch {
                    Write-Warning -Message ("Cannot update Java $FeatureVersion from ${Provider}: " + $_.Exception.GetBaseException().Message)
                }
            }
        }
        catch {
            Write-CommandError -Cmdlet $PSCmdlet -ErrorRecord $_
        }
    }
}
