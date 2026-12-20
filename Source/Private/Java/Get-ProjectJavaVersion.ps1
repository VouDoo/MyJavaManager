function Get-ProjectJavaVersion {

    <#

    .SYNOPSIS
    Get the Java version of a project.

    .DESCRIPTION
    Get the Java version written in the .myjavarc file of a directory, or of its closest parent directory that has one.

    .PARAMETER Path
    Path to the directory.

    .INPUTS
    None. You cannot pipe objects to Get-ProjectJavaVersion.

    .OUTPUTS
    System.String. The Java version, or nothing if there is no .myjavarc file.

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
            $File = Join-Path -Path $Directory.FullName -ChildPath ".myjavarc"
            if (Test-Path -LiteralPath $File -PathType Leaf) {
                Write-Debug -Message "Java version of the project read from `"$File`"."
                return "$(Get-Content -LiteralPath $File | Where-Object -FilterScript { $_.Trim() } | Select-Object -First 1)".Trim()
            }
        }
    }
}
