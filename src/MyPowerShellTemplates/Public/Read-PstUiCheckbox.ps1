function Read-PstUiCheckbox {
    <#
    .SYNOPSIS
        Prompts for a multi-select checkbox list using Cli, Inline, or Fullscreen display.

    .DESCRIPTION
        Shared display-mode checkbox list. Non-interactive hosts keep the supplied
        defaults and do not call ReadKey.

    .PARAMETER Item
        Checkbox labels.

    .PARAMETER Checked
        Initial checked state.

    .PARAMETER Title
        Heading shown above the items.

    .PARAMETER DisplayMode
        Auto, Cli, Inline, or Fullscreen.

    .PARAMETER NonInteractive
        Force the default path even when a console is present.

    .EXAMPLE
        Read-PstUiCheckbox -Item @('Public', 'Tests') -Checked @($true, $false) -DisplayMode Cli
        Returns a boolean array of the accepted ticks.

    .NOTES
        Version:        1.0
        Author:         numidia
        Creation Date:  2027-01-01
        Purpose/Change: Display-mode checkbox list
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingWriteHost', '', Justification = 'UI checkbox writes choices to the host in CLI and inline modes.')]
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
        [ValidateSet('Auto', 'Cli', 'Inline', 'Fullscreen')]
        [string]$DisplayMode = 'Auto',

        [Parameter(Mandatory = $false)]
        [switch]$NonInteractive
    )

    begin {
        Write-Debug -Message "Begin '$($MyInvocation.MyCommand.Name)' at '$(Get-Date)'"
    }

    process {
        try {
            $mode = Resolve-PstUiDisplayMode -DisplayMode $DisplayMode -NonInteractive:$NonInteractive
            $interactive = (Test-PstUiInteractiveHost) -and -not $NonInteractive
            if ($mode -eq 'Inline') {
                return (Read-PstInlineCheckboxCore -Item $Item -Checked $Checked -Title $Title)
            }
            if ($mode -eq 'Fullscreen') {
                return (Invoke-PstUiFullscreenSession -Action {
                        param($Theme)
                        Show-PstTuiCheckboxList -Item $Item -Checked $Checked -Theme $Theme -Title $Title
                    })
            }
            return (Read-PstUiCliCheckbox -Item $Item -Checked $Checked -Title $Title -Interactive:$interactive)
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
