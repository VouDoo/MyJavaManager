function Find-Java {

    <#

    .SYNOPSIS
    Find the JDKs installed on the computer.

    .DESCRIPTION
    Find the JDKs (Java Development Kits) that are not in the inventory file, e.g. installed with the installer of a vendor.
    Nothing is added to the inventory file: pass them to Add-JavaEntry to do it.
    The JDKs are searched in C:\Program Files, in the programs of the user, in ~\.jdks (IntelliJ IDEA) and in JAVA_HOME.

    .INPUTS
    None. You cannot pipe objects to Find-Java.

    .OUTPUTS
    System.Object. Objects with the path of each JDK, and a name for its Java entry.

    .EXAMPLE
    PS> Find-Java

    Name         Path
    ----         ----
    jdk-17.0.1.0 C:\Program Files\Java\jdk-17
    jdk-21.0.9.0 C:\Program Files\Eclipse Adoptium\jdk-21.0.9.10-hotspot

    Find the JDKs installed on the computer.

    .EXAMPLE
    PS> Find-Java | Add-JavaEntry

    Add all of them to the inventory file.

    .LINK
    https://github.com/VouDoo/MyJavaManager/blob/main/docs/cmdlet-help/Find-Java.md

    #>

    [OutputType([object[]])]
    [CmdletBinding()]
    param ()

    begin {
        $ErrorActionPreference = "Stop"
    }

    process {
        try {
            $Entries = @(Get-JavaEntry)
            $Names = @($Entries.Name)

            $Roots = $env:ProgramFiles, ${env:ProgramFiles(x86)}, "$env:LOCALAPPDATA\Programs", (Join-Path -Path $HOME -ChildPath ".jdks")
            # Two levels: C:\Program Files\<vendor>\<JDK>. Deeper ones belong to other programs.
            $Directories = @(
                $Roots | Where-Object -FilterScript { $_ -and (Test-Path -LiteralPath $_) } |
                    Get-ChildItem -Directory -Depth 1 -ErrorAction SilentlyContinue | Select-Object -ExpandProperty FullName
                foreach ($Target in "Process", "User", "Machine") { [System.Environment]::GetEnvironmentVariable("JAVA_HOME", $Target) }
            )

            $Jdks = $Directories | Where-Object -FilterScript {
                # Without javac.exe, it is often the Java of another program
                $_ -and (Test-JavaHomeDirectory -Path $_) -and (Test-Path -LiteralPath (Join-Path -Path $_ -ChildPath "bin\javac.exe"))
            } | ForEach-Object -Process { [PathFormat]::NormalizePath($_) } | Where-Object -FilterScript { $_ -notin $Entries.Path } | Sort-Object -Unique

            $FoundJava = foreach ($Path in $Jdks) {
                $Name = Get-JavaVersion -Path $Path
                # Same version from another vendor
                if ($Name -in $Names) { $Name = "$Name-$(Split-Path -Path $Path -Leaf)" }
                $Names += $Name
                [pscustomobject]@{ Name = $Name; Path = $Path }
            }
            if (-not $FoundJava) { Write-Information -MessageData "No other JDK was found." }
        }
        catch {
            Write-CommandError -Cmdlet $PSCmdlet -ErrorRecord $_
            return
        }

        # Outside the try block: it would also catch the errors of the next commands of the pipeline
        $FoundJava
    }
}
