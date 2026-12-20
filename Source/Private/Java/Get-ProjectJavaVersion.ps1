function Get-ProjectJavaVersion {

    <#

    .SYNOPSIS
    Get the Java version of a project.

    .DESCRIPTION
    Get the Java version written in the .myjavarc file of a directory, or of its closest parent directory that has one.
    Without this file, the .java-version file of other tools (jEnv, mise...) is used: only its Java version is read.
    From temurin-21.0.9, it is 21.0.9, then 21 to use another update when this one is not installed.

    .PARAMETER Path
    Path to the directory.

    .INPUTS
    None. You cannot pipe objects to Get-ProjectJavaVersion.

    .OUTPUTS
    System.String. The Java versions to look for, in this order, or nothing if there is no such file.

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
                if ($FileName -eq ".java-version") {
                    # 21.0.9 then 21 from temurin-21.0.9+10, and 8 from 1.8
                    $Groups = [regex]::Match($Version, "^(?:.*?-)?(?:1\.(?=\d))?((\d+)(?:\.\d+\.\d+(?:\.\d+)?)?)").Groups
                    $Version = $Groups[1].Value, $Groups[2].Value | Select-Object -Unique
                }
                return $Version
            }
        }
    }
}
