function Invoke-JavaAutoSwitch {

    <#

    .SYNOPSIS
    Switch to the Java version of the project of the current location.

    .DESCRIPTION
    Switch the current console to the Java version of the project (.myjavarc or .java-version file) when the location enters it,
    and back to the previous Java version when the location leaves it.
    This function runs at each prompt: it does nothing while the location is the same, and never throws.

    .INPUTS
    None. You cannot pipe objects to Invoke-JavaAutoSwitch.

    .OUTPUTS
    System.Void. None.

    .EXAMPLE
    PS> Invoke-JavaAutoSwitch
    Java version "jdk-21.0.13.1" is now in use.

    Switch to the Java version of the project.

    #>

    [OutputType([void])]
    [CmdletBinding()]
    param ()

    process {
        $Location = Get-Location -PSProvider FileSystem
        if ($Location.ProviderPath -eq $script:AutoSwitchLocation) { return }
        # No location: first prompt, or Java entry added since the last one
        $HasLocation = [bool] $script:AutoSwitchLocation
        $script:AutoSwitchLocation = $Location.ProviderPath

        try {
            $Versions = @(Get-ProjectJavaVersion -Path $Location.ProviderPath)
            $Version = "$Versions"
            if ($HasLocation -and $Version -eq $script:AutoSwitchVersion) { return }
            $script:AutoSwitchVersion = $Version

            # Java changed since the automatic switch (e.g. with Switch-JavaVersion): keep this choice instead of the previous Java
            if ($env:JAVA_HOME -ne $script:AutoSwitchLastJavaHome) { $script:AutoSwitchJavaHome = $null }

            if ($Version) {
                $Entry = $Versions | ForEach-Object -Process { Find-JavaEntry -Version $_ } | Select-Object -First 1
                if ($Entry -and (Test-JavaHomeDirectory -Path $Entry.Path)) {
                    if (-not $script:AutoSwitchJavaHome) { $script:AutoSwitchJavaHome = $env:JAVA_HOME }
                    Switch-JavaVersion -Path $Entry.Path -Target Process
                    $script:AutoSwitchLastJavaHome = $env:JAVA_HOME
                    return
                }
                # The last one: any update is accepted for a .java-version file, and the exact one may be the numbering of a vendor
                Write-Warning -Message "This project uses Java `"$($Versions[-1])`", which is not installed or not in the inventory. Add it with Install-Java or Add-JavaEntry."
            }

            # Outside a project, or without the Java version of the project: do not keep the one of the previous project
            if ($script:AutoSwitchJavaHome) {
                $JavaHome = $script:AutoSwitchJavaHome
                $script:AutoSwitchJavaHome = $null
                Switch-JavaVersion -Path $JavaHome -Target Process
            }
            $script:AutoSwitchLastJavaHome = $env:JAVA_HOME
        }
        catch {
            Write-Warning -Message ("Cannot switch to the Java version of the project: " + $_.Exception.Message)
        }
    }
}
