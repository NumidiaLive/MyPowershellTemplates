function Read-PstUiRadio {
    <#
    .SYNOPSIS
        Prompts for one radio choice using Cli, Inline, or Fullscreen display.

    .DESCRIPTION
        Single-select prompt for module consumers. Non-interactive hosts return -DefaultIndex.

    .PARAMETER Item
        Radio labels.

    .PARAMETER Title
        Heading shown above the items.

    .PARAMETER DisplayMode
        Auto, Cli, Inline, or Fullscreen.

    .PARAMETER DefaultIndex
        Index returned when the host is not interactive.

    .PARAMETER NonInteractive
        Force the default path.

    .EXAMPLE
        Read-PstUiRadio -Item @('Stable', 'Preview') -DisplayMode Inline

    .NOTES
        Version:        1.0
        Author:         numidia
        Creation Date:  2027-01-01
        Purpose/Change: Display-mode radio list
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingWriteHost', '', Justification = 'UI radio writes choices to the host in CLI and inline modes.')]
    [CmdletBinding()]
    [OutputType([int])]
    param (
        [Parameter(Mandatory = $true)]
        [string[]]$Item,

        [Parameter(Mandatory = $false)]
        [string]$Title = 'Choose one',

        [Parameter(Mandatory = $false)]
        [ValidateSet('Auto', 'Cli', 'Inline', 'Fullscreen')]
        [string]$DisplayMode = 'Auto',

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
            $mode = Resolve-PstUiDisplayMode -DisplayMode $DisplayMode -NonInteractive:$NonInteractive
            $interactive = (Test-PstUiInteractiveHost) -and -not $NonInteractive
            if ($mode -eq 'Inline') {
                return (Read-PstInlineRadioCore -Item $Item -Title $Title -StartIndex $DefaultIndex)
            }
            if ($mode -eq 'Fullscreen') {
                return (Invoke-PstUiFullscreenSession -Action {
                        param($Theme)
                        Show-PstTuiRadioList -Item $Item -Theme $Theme -Title $Title -StartIndex $DefaultIndex
                    })
            }
            return (Read-PstUiCliRadio -Item $Item -Title $Title -DefaultIndex $DefaultIndex -Interactive:$interactive)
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
