function Write-PstInlineSpinner {
    <#
    .SYNOPSIS
        Animates a spinner on a single console line.

    .DESCRIPTION
        Rewrites one line in place with a spinner glyph and label, then leaves a done marker.
        Uses the terminal's default colours. Non-interactive hosts print the done line once.
        Pass -ScriptBlock to run work while a single busy line is shown.

    .PARAMETER Label
        Status text shown beside the spinner.

    .PARAMETER DurationMilliseconds
        How long to animate when -ScriptBlock is omitted. Defaults to 1200.

    .PARAMETER ScriptBlock
        Optional work to run while the busy line is visible.

    .PARAMETER Ascii
        Force ASCII spinner frames.

    .EXAMPLE
        Write-PstInlineSpinner -Label 'Restoring packages'
        Animates a one-line spinner, then marks the line done.

    .NOTES
        Version:        1.0
        Author:         numidia
        Creation Date:  2027-01-01
        Purpose/Change: Inline TUI spinner
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingWriteHost', '', Justification = 'Inline TUI writes an in-place spinner to the console.')]
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $false)]
        [string]$Label = 'Working...',

        [Parameter(Mandatory = $false)]
        [int]$DurationMilliseconds = 1200,

        [Parameter(Mandatory = $false)]
        [scriptblock]$ScriptBlock,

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
            if ($NonInteractive) {
                Write-Host (Format-PstInlineSpinnerLine -Index 0 -Label $Label -Done -Ascii:$Ascii)
                if ($ScriptBlock) { & $ScriptBlock }
                return
            }
            Write-PstInlineSpinnerCore -Label $Label -DurationMilliseconds $DurationMilliseconds -ScriptBlock $ScriptBlock -Ascii:$Ascii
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
