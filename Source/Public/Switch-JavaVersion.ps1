function Switch-JavaVersion {

    <#

    .SYNOPSIS
    Switch Java version.

    .DESCRIPTION
    Switch the version of Java in use: set the JAVA_HOME environment variable and put %JAVA_HOME%\bin first in the Path.
    The current console is updated too. The other consoles already open keep their Java version.

    .PARAMETER Name
    Name of the Java entry from the inventory file to use, or Java version (such as 21) to use its latest update in the inventory file.
    Without it, select the Java entry from a menu.

    .PARAMETER Path
    Path to the Java home directory to use.

    .PARAMETER Target
    Where the change is saved: User (for your user, the default), Machine (for all users, requires administrator rights) or Process (for the current console only).

    .INPUTS
    System.Object. Java entry objects, as returned by Get-JavaEntry.

    .OUTPUTS
    System.Void. None.

    .EXAMPLE
    PS> Switch-JavaVersion -Name MyJava

    Select a Java version which is defined in the inventory file and use it in default scope (user scope).

    .EXAMPLE
    PS> Switch-JavaVersion 21

    Use the latest update of Java 21 which is defined in the inventory file in default scope (user scope).

    .EXAMPLE
    PS> Switch-JavaVersion

    (Interactive menu)

    Select a Java version which is defined in the inventory file using an interactive menu and use it in default scope (user scope).

    .EXAMPLE
    PS> Switch-JavaVersion -Name MyJava -Target Process

    Select a Java version which is defined in the inventory file and use it in process scope.

    .EXAMPLE
    PS> Switch-JavaVersion -Path C:\path\to\java_home_directory

    Use the Java version from the given path to a Java home directory in default scope (user scope).

    .LINK
    https://github.com/VouDoo/MyJavaManager/blob/main/docs/cmdlet-help/Switch-JavaVersion.md

    #>

    [OutputType([void])]
    [CmdletBinding(
        SupportsShouldProcess = $true,
        DefaultParameterSetName = "UseInventory"
    )]
    param (
        [Parameter(
            ParameterSetName = "UseInventory",
            Position = 0,
            ValueFromPipelineByPropertyName = $true,
            HelpMessage = "Name of the Java entry from the inventory file to use"
        )]
        [ArgumentCompleter({
                # Completers may run outside the module scope: call the private function inside the module
                & (Get-Module -Name MyJavaManager | Select-Object -First 1) { Get-JavaEntryCompletion -WordToComplete $args[0] } $args[2]
            })]
        [string] $Name,

        [Parameter(
            ParameterSetName = "UsePath",
            Mandatory = $true,
            HelpMessage = "Path to the Java home directory to use"
        )]
        [ValidateNotNullOrEmpty()]
        [string] $Path,

        [Parameter(
            HelpMessage = "Target scope of the environment variable"
        )]
        [ValidateSet("Machine", "User", "Process")]
        [string] $Target = "User"
    )

    begin {
        $ErrorActionPreference = "Stop"
    }

    process {
        try {
            if ($PSCmdlet.ParameterSetName -eq "UseInventory") {
                $Inventory = New-Object -TypeName Inventory
                $Inventory.ReadFile()

                # The name may be a Java version, e.g. 21
                $FoundEntry = if ($Name) { Find-JavaEntry -Version $Name }
                if ($FoundEntry) { $Name = $FoundEntry.Name }

                $Entry = Select-JavaEntry -Inventory $Inventory -Name $Name
                if (-not $Entry) { return }
                $Name = $Entry.Name
                $Path = $Entry.Path
            }
            else {
                # Resolve against the PowerShell location ($PWD, ~), not the .NET process working directory
                $Path = $PSCmdlet.GetUnresolvedProviderPathFromPSPath($Path)
            }

            if (-not (Test-JavaHomeDirectory -Path $Path)) {
                $Reason = if (Test-Path -LiteralPath $Path) { "it has no bin\java.exe" } else { "it does not exist" }
                $Message = "Path `"$Path`" is not a Java home directory: $Reason."
                if ($Name) { $Message += " To repair it, run Remove-JavaEntry `"$Name`", remove the directory if it is still there, then install this Java version again." }
                Write-Error -Message $Message
            }

            $Version = Get-JavaVersion -Path $Path

            if ($PSCmdlet.ShouldProcess("Java home directory in '$Target' scope", "Use $Path")) {
                Set-EnvJavaHome -Path $Path -Target $Target -Confirm:$false
                $EntryInfo = if ($Name -and $Name -ne $Version) { " (Java entry `"$Name`")" }
                $Message = "Java version `"$Version`"$EntryInfo is now in use."
                if ($Target -ne "Process") { $Message += " The other consoles already open keep their Java version." }
                Write-Information -MessageData $Message
            }
        }
        catch {
            Write-CommandError -Cmdlet $PSCmdlet -ErrorRecord $_
        }
    }
}
