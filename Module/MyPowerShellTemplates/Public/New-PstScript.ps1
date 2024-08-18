Function New-PstScript {
<#
.SYNOPSIS
    Creates a new script file from a base template.
.DESCRIPTION
    This function takes a name parameter, copies a script template, and saves it with the specified name.
.PARAMETER Name
    (Required) The name for the new script file.
.EXAMPLE
    New-PstScript -Name MyScript
    This example creates a new script file named MyScript.ps1 based on the template.
.NOTES
    Ensure that the template file Script.ps1 exists in the same directory as this script.
.LINK
    For more information on PowerShell scripting, visit: https://docs.microsoft.com/en-us/powershell/scripting/overview
#>
    [CmdletBinding()]
    param (
        [Parameter(Mandatory=$true,Position=0, HelpMessage = "The name for the new script file.")]
        [string]$Name
    )
    
    begin{
        Write-Debug -Message "Begin '$($MyInvocation.MyCommand.Name)' at '$(Get-Date)'"

        $templatePath = $Samples["Script.ps1"] 
        $newFilePath = "$Name.ps1"

        if (-Not (Test-Path $templatePath)) {
            throw "Template file not found: $templatePath"
        }else{
            Write-Verbose "Template file found: $templatePath"
        }
    }

    process {
        try {
            Write-Information -Message "Copy-Item -Path '$($templatePath)' -Destination '$(Join-Path (Get-Location) $newFilePath)'"

            Copy-Item -Path $templatePath -Destination $newFilePath

            Write-Output "New script file created: $newFilePath"
        }

        catch {
            if ($_.Exception -and $_.Exception.Message) {
                Write-Error "An error occurred: $($_.Exception.Message)"
            } else {
                Write-Error "An error occurred, but no additional information is available."
            }
        }
    }

    end{
        if ($?) {
            Write-Debug -Message "End '$($MyInvocation.MyCommand.Name)' at '$(Get-Date)'"
        }
    }
}
