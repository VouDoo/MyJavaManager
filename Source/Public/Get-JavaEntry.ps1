function Get-JavaEntry {

    <#

    .SYNOPSIS
    List your Java versions.

    .DESCRIPTION
    Get all the Java entries from the inventory file.
    The InUse property tells which ones are the JAVA_HOME of the current console.

    .INPUTS
    None. You cannot pipe objects to Get-JavaEntry.

    .OUTPUTS
    System.Object. Array of Java entry objects, or nothing when the inventory is empty.

    .EXAMPLE
    PS> Get-JavaEntry

    Name           Path                                                InUse
    ----           ----                                                -----
    jdk-8.0.3120.7 C:\Users\user\.myjavamanager\packages\jdk8u312-b07  False
    jdk-11.0.13.0  C:\Users\user\.myjavamanager\packages\jdk-11.0.13+8 False
    jdk-17.0.1.0   C:\Users\user\.myjavamanager\packages\jdk-17.0.1+12  True
    my_jdk         C:\Users\user\.myjavamanager\packages\jdk-17.0.1+12  True

    Get all the Java entries from the inventory file.

    .LINK
    https://github.com/VouDoo/MyJavaManager/blob/main/docs/cmdlet-help/Get-JavaEntry.md

    #>

    [OutputType([object[]])]
    [CmdletBinding()]
    param ()

    begin {
        $ErrorActionPreference = "Stop"
    }

    process {
        $Inventory = New-Object -TypeName Inventory
        try {
            $Inventory.ReadFile()
        }
        catch {
            Write-CommandError -Cmdlet $PSCmdlet -ErrorRecord $_
            return
        }

        # Outside the try block: it would also catch the errors of the next commands of the pipeline
        $Inventory.JavaEntries | Select-Object -Property Name, Path, @{
            Name       = "InUse"
            Expression = { $_.Path -eq "$env:JAVA_HOME".TrimEnd("\") }
        }
    }
}
