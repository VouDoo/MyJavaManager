function Switch-JavaVersion {

    <#

    .SYNOPSIS
    Switch Java version.

    .DESCRIPTION
    Switch the version of Java which is being used in a specific environment target scope.

    .PARAMETER Name
    Name of the Java entry from the inventory file to use.

    .PARAMETER Path
    Path to the Java home directory to use.

    .PARAMETER Target
    Target scope of the environment variable.

    .INPUTS
    None. You cannot pipe objects to Switch-JavaVersion.

    .OUTPUTS
    System.Void. None.

    .EXAMPLE
    PS> Switch-JavaVersion -Name MyJava

    Select a Java version which is defined in the inventory file and use it in default scope (user scope).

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
        $InformationPreference = "Continue"
        $ErrorActionPreference = "Stop"
    }

    process {
        if ($PSCmdlet.ParameterSetName -eq "UseInventory") {
            $Inventory = New-Object -TypeName Inventory

            if (-not $Inventory.FileExists()) {
                Write-Error -Message "The inventory file does not exist."
            }

            $Inventory.ReadFile()

            if (-not $Inventory.JavaEntries) {
                Write-Error -Message "There is no Java entry in the inventory."
            }

            $JavaEntryNames = @()
            $Inventory.JavaEntries | ForEach-Object -Process {
                $JavaEntryNames += $_.Name
            }

            if (-not $Name) {
                if ([Environment]::UserInteractive) {
                    $Name = Use-InteractiveSelectionMenu -Items $JavaEntryNames -Header "Select Java entry:"
                    if (-not $Name) { return }
                }
                else {
                    Write-Error -Message "Parameter `"Name`" cannot be an empty string."
                }
            }

            if (-not $Inventory.JavaEntryExists($Name)) {
                Write-Error -Message "Java entry with name `"$Name`" does not exist."
            }

            $Path = $Inventory.GetJavaEntry($Name).Path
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
            Set-EnvJavaHome -Path $Path -Target $Target
            $Message = "Java version `"$Version`" is now in use."
            if ($Target -ne "Process") { $Message += " The other consoles already open keep their Java version." }
            Write-Information -MessageData $Message
        }
    }
}
