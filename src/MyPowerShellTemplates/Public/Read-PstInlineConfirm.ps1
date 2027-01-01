function Read-PstInlineConfirm {
    <#
    .SYNOPSIS
        Asks a yes/no question in the current terminal scrollback.

    .DESCRIPTION
        Prints the prompt and Yes/No choices using the terminal's default colours.
        Left/Right or Y/N chooses. Enter accepts. Esc answers No.
        Non-interactive hosts return $false unless -DefaultYes is set.

    .PARAMETER Prompt
        Question text.

    .PARAMETER DefaultYes
        Start on Yes, and return Yes in non-interactive fallback.

    .EXAMPLE
        Read-PstInlineConfirm -Prompt 'Overwrite the file?'
        Returns $true for Yes and $false for No.

    .NOTES
        Version:        1.0
        Author:         numidia
        Creation Date:  2027-01-01
        Purpose/Change: Inline TUI confirm
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingWriteHost', '', Justification = 'Inline TUI writes confirm lines to the console.')]
    [CmdletBinding()]
    [OutputType([bool])]
    param (
        [Parameter(Mandatory = $true)]
        [string]$Prompt,

        [Parameter(Mandatory = $false)]
        [switch]$DefaultYes,

        [Parameter(Mandatory = $false)]
        [switch]$NonInteractive
    )

    begin {
        Write-Debug -Message "Begin '$($MyInvocation.MyCommand.Name)' at '$(Get-Date)'"
    }

    process {
        try {
            if ($NonInteractive -or -not (Test-PstInlineInteractiveHost)) {
                return [bool]$DefaultYes
            }
            return (Read-PstInlineConfirmCore -Prompt $Prompt -DefaultYes:$DefaultYes)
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
