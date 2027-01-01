function Read-PstInlineInput {
    <#
    .SYNOPSIS
        Reads a line of text in the current terminal scrollback.

    .DESCRIPTION
        Rewrites the prompt and the current value in place. Enter accepts a value
        that passes -Validate. Esc cancels and returns $null.
        Non-interactive hosts return -Default.

    .PARAMETER Prompt
        Question shown above the input line.

    .PARAMETER Default
        Initial value, and the value returned when the host is not interactive.

    .PARAMETER Validate
        Optional script block that receives the text and returns $true when it is valid.

    .PARAMETER NonInteractive
        Return -Default without reading a key.

    .EXAMPLE
        Read-PstInlineInput -Prompt 'Module name' -Default 'MyModule'
        Returns the entered name.

    .NOTES
        Version:        1.0
        Author:         numidia
        Creation Date:  2027-01-01
        Purpose/Change: Inline TUI text input
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingWriteHost', '', Justification = 'Inline TUI writes input lines to the console.')]
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $true)]
        [string]$Prompt,

        [Parameter(Mandatory = $false)]
        [string]$Default = '',

        [Parameter(Mandatory = $false)]
        [scriptblock]$Validate,

        [Parameter(Mandatory = $false)]
        [switch]$NonInteractive
    )

    begin {
        Write-Debug -Message "Begin '$($MyInvocation.MyCommand.Name)' at '$(Get-Date)'"
    }

    process {
        try {
            if ($NonInteractive -or -not (Test-PstInlineInteractiveHost)) {
                return $Default
            }
            return (Read-PstInlineInputCore -Prompt $Prompt -Default $Default -Validate $Validate)
        }
        catch {
            if ($_.Exception -and $_.Exception.Message) {
                Write-Error "An error occurred: $($_.Exception.Message)"
            }
            else {
                Write-Error 'An error occurred, but no additional information is available.'
            }
        }
    }

    end {
        Write-Debug -Message "End '$($MyInvocation.MyCommand.Name)' at '$(Get-Date)'"
    }
}
