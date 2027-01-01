function Read-PstInlineCheckbox {
    <#
    .SYNOPSIS
        Shows a multi-select checkbox list in the current terminal scrollback.

    .DESCRIPTION
        Prints only the checkbox lines, using the terminal's default colours.
        Space toggles the current item. Enter accepts. Esc cancels and returns $null.
        Non-interactive hosts keep the supplied defaults.

    .PARAMETER Item
        Checkbox labels.

    .PARAMETER Checked
        Initial checked state for each item.

    .PARAMETER Title
        Optional heading printed above the items.

    .EXAMPLE
        Read-PstInlineCheckbox -Item @('Public', 'Tests') -Checked @($true, $false)
        Returns a boolean array of the accepted ticks.

    .NOTES
        Version:        1.0
        Author:         numidia
        Creation Date:  2027-01-01
        Purpose/Change: Inline TUI checkbox list
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingWriteHost', '', Justification = 'Inline TUI writes checkbox lines to the console.')]
    [CmdletBinding()]
    [OutputType([bool[]])]
    param (
        [Parameter(Mandatory = $true)]
        [string[]]$Item,

        [Parameter(Mandatory = $false)]
        [bool[]]$Checked,

        [Parameter(Mandatory = $false)]
        [string]$Title = 'Select items',

        [Parameter(Mandatory = $false)]
        [switch]$NonInteractive
    )

    begin {
        Write-Debug -Message "Begin '$($MyInvocation.MyCommand.Name)' at '$(Get-Date)'"
    }

    process {
        try {
            if ($NonInteractive -or -not (Test-PstInlineInteractiveHost)) {
                $state = @()
                for ($i = 0; $i -lt @($Item).Count; $i++) {
                    $value = $false
                    if ($Checked -and $i -lt @($Checked).Count) {
                        $value = [bool]$Checked[$i]
                    }
                    $state += $value
                }
                return [bool[]]$state
            }
            return (Read-PstInlineCheckboxCore -Item $Item -Checked $Checked -Title $Title)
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
