function Test-NewerJavaPackage {

    <#

    .SYNOPSIS
    Test if a Java package is newer than another one.

    .DESCRIPTION
    Compare the names of two packages of the same provider and of the same Java version, e.g. jdk-21.0.13.1+2 and jdk-21.0.13+11.

    .PARAMETER Name
    Name of the package.

    .PARAMETER OtherName
    Name of the package to compare with.

    .INPUTS
    None. You cannot pipe objects to Test-NewerJavaPackage.

    .OUTPUTS
    System.Boolean. True if the package is newer. False if it is older, the same, or if the names cannot be compared.

    .EXAMPLE
    PS> Test-NewerJavaPackage -Name jdk-21.0.13.1+2 -OtherName jdk-21.0.13+11
    $true

    Test if a Java package is newer than another one.

    #>

    [OutputType([bool])]
    [CmdletBinding()]
    param (
        [Parameter(
            Mandatory = $true,
            HelpMessage = "Name of the package"
        )]
        [string] $Name,

        [Parameter(
            Mandatory = $true,
            HelpMessage = "Name of the package to compare with"
        )]
        [string] $OtherName
    )

    process {
        # Names with another beginning are not versions of the same package
        if (($Name -replace "\d.*") -ne ($OtherName -replace "\d.*")) { return $false }

        # Numbers of the same length can be compared as text. "." comes after "+" and "-": 21.0.13.1+2 is newer than 21.0.13+11
        $Key, $OtherKey = $Name, $OtherName | ForEach-Object -Process {
            [regex]::Replace($_, "\d+", { $args[0].Value.PadLeft(10, "0") })
        }
        [string]::CompareOrdinal($Key, $OtherKey) -gt 0
    }
}
