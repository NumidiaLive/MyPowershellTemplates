function Read-PstInlineRadio {
    <#
    .SYNOPSIS
        Shows a single-select radio list in the current terminal scrollback.

    .DESCRIPTION
        Prints the radio rows, using the terminal's default colours, and collapses
        them to one summary line. Non-interactive hosts return -DefaultIndex.

    .PARAMETER Item
        Radio labels.

    .PARAMETER Title
        Heading printed above the items.

    .PARAMETER StartIndex
        Initially selected item.

    .PARAMETER DefaultIndex
        Index returned when the host is not interactive.

    .PARAMETER NonInteractive
        Return -DefaultIndex without reading a key.

    .EXAMPLE
        Read-PstInlineRadio -Item @('Stable', 'Preview') -Title 'Channel'
        Returns the selected index, or -1 when cancelled.

    .NOTES
        Version:        1.0
        Author:         numidia
        Creation Date:  2027-01-01
        Purpose/Change: Inline TUI radio list
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingWriteHost', '', Justification = 'Inline TUI writes radio lines to the console.')]
    [CmdletBinding()]
    [OutputType([int])]
    param (
        [Parameter(Mandatory = $true)]
        [string[]]$Item,

        [Parameter(Mandatory = $false)]
        [string]$Title = 'Choose one',

        [Parameter(Mandatory = $false)]
        [int]$StartIndex = 0,

        [Parameter(Mandatory = $false)]
        [int]$DefaultIndex = 0,

        [Parameter(Mandatory = $false)]
        [switch]$NonInteractive
    )

    begin {
        Write-Debug -Message "Begin '$($MyInvocation.MyCommand.Name)' at '$(Get-Date)'"
    }

    process {
        try {
            if ($NonInteractive -or -not (Test-PstInlineInteractiveHost)) {
                return (Resolve-PstTuiRadioIndex -Index $DefaultIndex -Count @($Item).Count)
            }
            return (Read-PstInlineRadioCore -Item $Item -Title $Title -StartIndex $StartIndex)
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
