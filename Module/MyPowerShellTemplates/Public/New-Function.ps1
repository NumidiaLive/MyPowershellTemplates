Function New-Function {
<#
.SYNOPSIS
    Creates a new PowerShell function from a base template.
.DESCRIPTION
    This function takes an approved verb and noun, copies a function template, and renames the file and function block to the specified verb-noun combination.
.PARAMETER Verb
    (Required) The approved verb for the function name.
.PARAMETER Noun
    (Required) The noun for the function name.
.EXAMPLE
    New-FunctionFromTemplate -Verb Get -Noun Item
    This example creates a new function file named Get-Item.ps1 with the function name Get-Item.
.NOTES
    Ensure that the template file function.ps1 exists in the same directory as this script.
.LINK
    For more information on approved verbs, visit: https://docs.microsoft.com/en-us/powershell/scripting/developer/cmdlet/approved-verbs-for-windows-powershell-commands
#>
    [CmdletBinding()]
    param (
        [Parameter(Mandatory=$true,Position=0, HelpMessage = "The approved verb for the function name.")]
        [ValidateSet("Add", "Clear", "Close", "Copy", "Enter", "Exit", "Find", "Format", "Get", "Hide", "Join", "Lock", "Move", "New", "Open", "Optimize", "Pop", "Push", "Redo", "Remove", "Rename", "Reset", "Resize", "Search", "Select", "Set", "Show", "Skip", "Split", "Step", "Switch", "Undo", "Unlock", "Watch", "Write")]
        [string]$Verb,
        [Parameter(Mandatory=$true,Position=1, HelpMessage = "The noun for the function name.")]
        [string]$Noun
    )
    
    begin{
        Write-Debug -Message "Begin '$($MyInvocation.MyCommand.Name)' at '$(Get-Date)'"

        $templatePath = $Samples["Function.ps1"]
        $newFunctionName = "$Verb-$Noun"
        $newFilePath = "$newFunctionName.ps1"

        if (-Not (Test-Path $templatePath)) {
            throw "Template file not found: $templatePath"
        } else {
            Write-Verbose "Template file found: $templatePath"
        }
    }

    process {
        try {
            Write-Verbose "Getting file content from '$($templatePath)'"
            $templateContent = Get-Content -Path $templatePath -Raw

            Write-Verbose "Replacing '""Function Verb-Noun"" with ""Function $($newFunctionName)""' "
            $newContent = $templateContent -replace "Function Verb-Noun", "Function $newFunctionName"

            Write-Verbose "Set-Content to path '$($newFilePath)'"
            $newContent | Set-Content -Path $newFilePath

            Write-Output "New function file created: $newFilePath"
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