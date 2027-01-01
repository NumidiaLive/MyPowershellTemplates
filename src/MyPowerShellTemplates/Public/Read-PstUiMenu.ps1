function Read-PstUiMenu {
    <#
    .SYNOPSIS
        Prompts for one menu choice using Cli, Inline, or Fullscreen display.

    .DESCRIPTION
        Shared display-mode menu for module consumers. Auto uses Get-PstUiCapability.
        Cli prints a numbered list. Inline draws in the current scrollback.
        Fullscreen takes over the screen and restores it afterwards.
        Non-interactive hosts never call ReadKey. They return -DefaultIndex.

    .PARAMETER Item
        Menu labels.

    .PARAMETER Title
        Heading shown above the items.

    .PARAMETER DisplayMode
        Auto, Cli, Inline, or Fullscreen.

    .PARAMETER DefaultIndex
        Zero-based index returned when the host is not interactive.

    .PARAMETER NonInteractive
        Force the CLI default path even when a console is present.

    .EXAMPLE
        Read-PstUiMenu -Item @('Build', 'Test', 'Quit') -DisplayMode Inline
        Returns the selected index, or -1 when cancelled.

    .NOTES
        Version:        1.0
        Author:         numidia
        Creation Date:  2027-01-01
        Purpose/Change: Display-mode menu
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingWriteHost', '', Justification = 'UI menu writes choices to the host in CLI and inline modes.')]
    [CmdletBinding()]
    [OutputType([int])]
    param (
        [Parameter(Mandatory = $true)]
        [string[]]$Item,

        [Parameter(Mandatory = $false)]
        [string]$Title = 'Select an item',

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
                return (Read-PstInlineMenuCore -Item $Item -Title $Title -StartIndex $DefaultIndex)
            }
            if ($mode -eq 'Fullscreen') {
                return (Invoke-PstUiFullscreenSession -Action {
                        param($Theme)
                        Show-PstTuiMenu -Item $Item -Theme $Theme -Title $Title -StartIndex $DefaultIndex
                    })
            }
            return (Read-PstUiCliMenu -Item $Item -Title $Title -DefaultIndex $DefaultIndex -Interactive:$interactive)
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
