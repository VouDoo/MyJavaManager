function Write-CommandError {

    <#

    .SYNOPSIS
    Write the error of a command of the module.

    .DESCRIPTION
    Report an error that stops a command, the way the caller asks for it.
    With -ErrorAction, this choice applies. Without it, the error stops the command only: it can be caught, and the script of the caller goes on.

    .PARAMETER Cmdlet
    The $PSCmdlet variable of the command.

    .PARAMETER ErrorRecord
    The error.

    .INPUTS
    None. You cannot pipe objects to Write-CommandError.

    .OUTPUTS
    System.Void. None.

    .EXAMPLE
    PS> Write-CommandError -Cmdlet $PSCmdlet -ErrorRecord $_

    Report the error caught by a command.

    #>

    [OutputType([void])]
    [CmdletBinding()]
    param (
        [Parameter(
            Mandatory = $true,
            HelpMessage = "The PSCmdlet variable of the command"
        )]
        [System.Management.Automation.PSCmdlet] $Cmdlet,

        [Parameter(
            Mandatory = $true,
            HelpMessage = "The error"
        )]
        [System.Management.Automation.ErrorRecord] $ErrorRecord
    )

    process {
        if ($Cmdlet.MyInvocation.BoundParameters.ContainsKey("ErrorAction")) {
            $Cmdlet.WriteError($ErrorRecord)
        }
        else {
            $Cmdlet.ThrowTerminatingError($ErrorRecord)
        }
    }
}
