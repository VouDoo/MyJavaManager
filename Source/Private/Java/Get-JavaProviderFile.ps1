function Get-JavaProviderFile {

    <#

    .SYNOPSIS
    Get Java provider files.

    .DESCRIPTION
    Get the JSON files of the providers Java can be downloaded from:
    the built-in ones of the module, then the user ones in ~\.java_packages\providers.
    A user provider replaces a built-in provider of the same name.

    .PARAMETER Directory
    Directories to read the provider files from, in order: a file replaces the files of the same name in the previous directories.

    .INPUTS
    None. You cannot pipe objects to Get-JavaProviderFile.

    .OUTPUTS
    System.Collections.Hashtable. Provider names (case-insensitive) and the paths of their files.

    .EXAMPLE
    PS> Get-JavaProviderFile

    Name                           Value
    ----                           -----
    Adoptium                       C:\path\to\module\Providers\Adoptium.json

    Get Java provider files.

    #>

    [OutputType([hashtable])]
    [CmdletBinding()]
    param (
        [Parameter(
            HelpMessage = "Directories to read the provider files from"
        )]
        [string[]] $Directory = @(
            (Join-Path -Path $PSScriptRoot -ChildPath "Providers"),
            (Join-Path -Path $HOME -ChildPath ".java_packages\providers")
        )
    )

    process {
        $ProviderFiles = @{}
        foreach ($ProviderDirectory in $Directory) {
            Get-ChildItem -Path $ProviderDirectory -Filter "*.json" -File -ErrorAction SilentlyContinue | ForEach-Object -Process {
                $ProviderFiles[$_.BaseName] = $_.FullName
            }
        }
        $ProviderFiles
    }
}
