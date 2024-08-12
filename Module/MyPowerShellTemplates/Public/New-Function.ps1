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
        # Write-Debug -Message "Begin '$($MyInvocation.MyCommand.Name)' at '$(Get-Date)'"

        # Write-Verbose -Message "Test '$($Parameter)'"

        # Write-Verbose -Message "Test '$($Parameter2)'"

        # $result = @{}

        $templatePath = $Samples["Function.ps1"]
        $newFunctionName = "$Verb-$Noun"
        $newFilePath = "$newFunctionName.ps1"

        if (-Not (Test-Path $templatePath)) {
            Write-Error "Template file not found: $templatePath"
            return
        }
    }

    process {
        try {
            # Write-Information -Message "Parameter is '$($Parameter)'"
            # Write-Information -Message "Parameter2 is '$($Parameter2)', if true write a warning, else write error and exit."

            # if($Parameter2){
            #     Write-Warning -Message "Testing a Warning"
            # }else{
            #     Write-Error -Message "Testing a Error"
            #     exit
            # }

            $templateContent = Get-Content -Path $templatePath -Raw
            $newContent = $templateContent -replace "Function New-Function", "Function $newFunctionName"
            $newContent = $templateContent -replace "Function Verb-Noun", "Function $newFunctionName"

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