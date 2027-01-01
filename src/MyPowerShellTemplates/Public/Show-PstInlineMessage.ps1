function Show-PstInlineMessage {
    <#
    .SYNOPSIS
        Shows an info, warning, or error box in the current scrollback.

    .DESCRIPTION
        Draws a small box with the terminal's default colours. An interactive host
        waits for a key, then collapses the box to one summary line.
        Non-interactive hosts print the box and return.

    .PARAMETER Message
        Text shown in the box.

    .PARAMETER Kind
        Info, Warn, or Error.

    .PARAMETER Ascii
        Force ASCII box drawing.

    .PARAMETER NonInteractive
        Print the box and return without waiting for a key.

    .EXAMPLE
        Show-PstInlineMessage -Message 'Settings saved.' -Kind Info

    .NOTES
        Version:        1.0
        Author:         numidia
        Creation Date:  2027-01-01
        Purpose/Change: Inline TUI message box
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingWriteHost', '', Justification = 'Inline TUI writes a message box to the console.')]
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true)]
        [string]$Message,

        [Parameter(Mandatory = $false)]
        [ValidateSet('Info', 'Warn', 'Error')]
        [string]$Kind = 'Info',

        [Parameter(Mandatory = $false)]
        [switch]$Ascii,

        [Parameter(Mandatory = $false)]
        [switch]$NonInteractive
    )

    begin {
        Write-Debug -Message "Begin '$($MyInvocation.MyCommand.Name)' at '$(Get-Date)'"
    }

    process {
        try {
            if ($NonInteractive -or -not (Test-PstInlineInteractiveHost)) {
                foreach ($line in @(Format-PstInlineMessage -Message $Message -Kind $Kind -Ascii:$Ascii)) {
                    Write-Host $line
                }
                return
            }
            Show-PstInlineMessageCore -Message $Message -Kind $Kind -Ascii:$Ascii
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
