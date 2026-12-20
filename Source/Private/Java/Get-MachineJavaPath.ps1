function Get-MachineJavaPath {

    <#

    .SYNOPSIS
    Get the directory of the Java found in the machine Path.

    .DESCRIPTION
    Get the first directory of the Path environment variable in Machine scope that contains java.exe.
    Windows puts the machine Path before the user one, so new consoles use this Java whatever the user Path.

    .INPUTS
    None. You cannot pipe objects to Get-MachineJavaPath.

    .OUTPUTS
    System.String. Path to the directory, or nothing if there is no Java in the machine Path.

    .EXAMPLE
    PS> Get-MachineJavaPath
    C:\Program Files\Common Files\Oracle\Java\javapath

    Get the directory of the Java found in the machine Path.

    #>

    [OutputType([string])]
    [CmdletBinding()]
    param ()

    process {
        # Windows expands %JAVA_HOME% with its Machine value here, not with the one of the current session
        $JavaHome = [System.Environment]::GetEnvironmentVariable("JAVA_HOME", [System.EnvironmentVariableTarget]::Machine)

        Import-BatchPathsFromEnvPath -Target Machine | ForEach-Object -Process {
            [System.Environment]::ExpandEnvironmentVariables($_.Replace("%JAVA_HOME%", $JavaHome)).TrimEnd("\")
        } | Where-Object -FilterScript {
            # Not Test-Path: it fails on invalid paths (e.g. quoted), which the Path may contain
            [System.IO.File]::Exists("$_/java.exe")
        } | Select-Object -First 1
    }
}
