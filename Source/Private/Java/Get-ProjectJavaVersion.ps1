function Get-ProjectJavaVersion {

    <#

    .SYNOPSIS
    Get the Java version of a project.

    .DESCRIPTION
    Get the Java version written in the .myjavarc file of a directory, or of its closest parent directory that has one.
    Without this file, the .java-version file of other tools (jEnv, mise...) is used: only its Java version is read, e.g. 21 from temurin-21.0.9.

    .PARAMETER Path
    Path to the directory.

    .INPUTS
    None. You cannot pipe objects to Get-ProjectJavaVersion.

    .OUTPUTS
    System.String. The Java version, or nothing if there is no such file.

    .EXAMPLE
    PS> Get-ProjectJavaVersion -Path C:\path\to\project\src
    21

    Get the Java version of a project.

    #>

    [OutputType([string])]
    [CmdletBinding()]
    param (
        [Parameter(
            Mandatory = $true,
            HelpMessage = "Path to the directory"
        )]
        [string] $Path
    )

    process {
        for ($Directory = [System.IO.DirectoryInfo] $Path; $Directory; $Directory = $Directory.Parent) {
            foreach ($FileName in ".myjavarc", ".java-version") {
                $File = Join-Path -Path $Directory.FullName -ChildPath $FileName
                if (-not (Test-Path -LiteralPath $File -PathType Leaf)) { continue }

                Write-Debug -Message "Java version of the project read from `"$File`"."
                $Version = "$(Get-Content -LiteralPath $File | Where-Object -FilterScript { $_.Trim() } | Select-Object -First 1)".Trim()
                # Feature version: 21 from 21.0.9 or temurin-21.0.9+10, and 8 from 1.8
                if ($FileName -eq ".java-version") { $Version = [regex]::Match($Version, "^(?:.*?-)?(?:1\.(?=\d))?(\d+)").Groups[1].Value }
                return $Version
            }
        }
    }
}
