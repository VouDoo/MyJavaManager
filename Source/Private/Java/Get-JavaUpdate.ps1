function Get-JavaUpdate {

    <#

    .SYNOPSIS
    Get the exact Java version of a Java home directory.

    .DESCRIPTION
    Get the Java version written in the "release" file of a Java home directory, or else the one of java.exe.
    The version of java.exe is not always the one of Java: it is 11.41.0.23 for Java 11.0.8 from Azul Zulu.

    .PARAMETER Path
    Path to the Java home directory.

    .INPUTS
    None. You cannot pipe objects to Get-JavaUpdate.

    .OUTPUTS
    System.Version. The Java version, with four numbers.

    .EXAMPLE
    PS> Get-JavaUpdate -Path C:\path\to\java_home_directory

    Major  Minor  Build  Revision
    -----  -----  -----  --------
    21     0      13     1

    Get the exact Java version of a Java home directory.

    #>

    [OutputType([version])]
    [CmdletBinding()]
    param (
        [Parameter(
            Mandatory = $true,
            HelpMessage = "Path to the Java home directory"
        )]
        [string] $Path
    )

    process {
        # JAVA_VERSION="21.0.13.1", or "1.8.0_392" for Java 8
        $Release = Get-Content -LiteralPath (Join-Path -Path $Path -ChildPath "release") -ErrorAction SilentlyContinue
        if ("$Release" -match 'JAVA_VERSION="(?:1\.)?(\d+(?:[._]\d+)*)') {
            $Numbers = [int[]] ($Matches[1] -split "[._]")
        }
        else {
            $Numbers = [int[]] ((Get-JavaVersion -Path $Path) -replace "^\w+-" -split "\.")
            # java.exe of Java 8: 8.0.3920.8 is 8.0.392 (8u392)
            if ($Numbers[0] -eq 8) { $Numbers = 8, 0, [int] [System.Math]::Floor($Numbers[2] / 10) }
        }
        [version] (($Numbers + 0, 0, 0)[0..3] -join ".")
    }
}
