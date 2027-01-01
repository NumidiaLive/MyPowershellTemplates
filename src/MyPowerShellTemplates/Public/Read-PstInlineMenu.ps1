function Read-PstInlineMenu {
    <#
    .SYNOPSIS
        Shows an arrow-key selection menu in the current terminal scrollback.

    .DESCRIPTION
        Prints only the menu lines, using the terminal's default colours.
        When the choice is made the menu collapses to one summary line.
        Non-interactive or redirected hosts return -DefaultIndex and do not call ReadKey.

    .PARAMETER Item
        Menu labels.

    .PARAMETER Title
        Optional heading printed above the items.

    .PARAMETER StartIndex
        Initially selected item.

    .EXAMPLE
        Read-PstInlineMenu -Item @('Build', 'Test', 'Quit') -Title 'Actions'
        Returns the selected index, or -1 when cancelled.

    .NOTES
        Version:        1.0
        Author:         numidia
        Creation Date:  2027-01-01
        Purpose/Change: Inline TUI selection menu
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingWriteHost', '', Justification = 'Inline TUI writes menu lines to the console.')]
    [CmdletBinding()]
    [OutputType([int])]
    param (
        [Parameter(Mandatory = $true)]
        [string[]]$Item,

        [Parameter(Mandatory = $false)]
        [string]$Title = 'Select an item',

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
                $fallback = $DefaultIndex
                if ($PSBoundParameters.ContainsKey('StartIndex') -and -not $PSBoundParameters.ContainsKey('DefaultIndex')) {
                    $fallback = $StartIndex
                }
                return (Resolve-PstTuiRadioIndex -Index $fallback -Count @($Item).Count)
            }
            return (Read-PstInlineMenuCore -Item $Item -Title $Title -StartIndex $StartIndex)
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
