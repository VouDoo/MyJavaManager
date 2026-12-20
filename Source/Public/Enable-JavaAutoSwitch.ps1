function Enable-JavaAutoSwitch {

    <#

    .SYNOPSIS
    Enable the automatic switch of the Java version in projects.

    .DESCRIPTION
    Switch the Java version of the current console when you enter a project, i.e. a directory with a .myjavarc file.
    The file contains a Java version (21, or 21.0.2 for exactly this update) or the name of a Java entry from the inventory file.
    Without a .myjavarc file, the Java version of a .java-version file (jEnv, mise...) is used: its exact update if it is in the inventory file, or else the latest one of the same Java version.
    When you leave the project, the console goes back to the previous Java version.
    It works by extending the prompt function: run it after the tools that customize the prompt.

    .INPUTS
    None. You cannot pipe objects to Enable-JavaAutoSwitch.

    .OUTPUTS
    System.Void. None.

    .EXAMPLE
    PS> Enable-JavaAutoSwitch

    Enable the automatic switch in the current console. Add this line to your PowerShell profile to enable it in every console.

    .EXAMPLE
    PS> Set-Content .myjavarc 21

    Use Java 21 in the project of the current directory.

    .LINK
    https://github.com/VouDoo/MyJavaManager/blob/main/docs/cmdlet-help/Enable-JavaAutoSwitch.md

    #>

    [OutputType([void])]
    [CmdletBinding(SupportsShouldProcess = $true)]
    param ()

    process {
        $Prompt = $function:global:prompt
        if ("$Prompt" -match "Invoke-JavaAutoSwitch") {
            Write-Debug -Message "The automatic switch is already enabled."
            return
        }

        if ($PSCmdlet.ShouldProcess("Prompt of the current console", "Enable the automatic switch of the Java version")) {
            $Module = $ExecutionContext.SessionState.Module
            $function:global:prompt = {
                $Succeeded = $?
                & $Module { Invoke-JavaAutoSwitch }
                # Give $? back to the original prompt, which may show the status of the last command
                if (-not $Succeeded) { Write-Error -Message "Last command failed" -ErrorAction Ignore }
                & $Prompt
            }.GetNewClosure()
        }
    }
}
