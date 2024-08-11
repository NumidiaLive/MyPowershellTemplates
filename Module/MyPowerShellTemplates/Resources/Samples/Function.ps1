Function Verb-Noun {
<#
.SYNOPSIS
    Brief summary of function 
.DESCRIPTION
    Fuction description
.PARAMETER Parameter
    (Required) or not? Describe parameter usuage
.PARAMETER Parameter2
    (Required) or not? Describe parameter usuage
.EXAMPLE
    Give Examples of the function usuage
.NOTES
    Any other notes the user may need to know bout the function
.LINK
    Any Links with addtional information on the use of the function
#>
    [CmdletBinding()]
    param (
        [Parameter(Mandatory=$true,Position=0, HelpMessage = "ParamterMessage")]
        [string]$Parameter,
        [Parameter(Mandatory=$true,Position=1, HelpMessage = "Paramter2Message")]
        [boolean]$Parameter2
    )
    
    begin{
        Write-Debug -Message "Begin '$($MyInvocation.MyCommand.Name)' at '$(Get-Date)'"

        Write-Information -Message "Test '$($Parameter)'"

        Write-Information -Message "Test '$($Parameter2)'"

        $result = @{}
    }

    process {
        try {
            Write-Information -Message "Parameters passed: $($Parameter), $($Parameter2)"
            if($Parameter2){
                Write-Warning -Message "Testing a Warning"
            }else{
                Write-Error -Message "Testing a Error"
                exit
            }

            Write-Output "Success $($MyInvocation.MyCommand.Name) at '$(Get-Date)'"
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