function Read-PstUiConfirm {
    <#
    .SYNOPSIS
        Asks a yes/no question using Cli, Inline, or Fullscreen display.

    .DESCRIPTION
        Shared display-mode confirm. Non-interactive hosts return $false unless
        -DefaultYes is set. They do not call ReadKey.

    .PARAMETER Prompt
        Question text.

    .PARAMETER DisplayMode
        Auto, Cli, Inline, or Fullscreen.

    .PARAMETER DefaultYes
        Default answer when the host is not interactive, and the starting choice.

    .PARAMETER NonInteractive
        Force the default path even when a console is present.

    .EXAMPLE
        Read-PstUiConfirm -Prompt 'Continue?' -DisplayMode Inline
        Returns $true for Yes and $false for No.

    .NOTES
        Version:        1.0
        Author:         numidia
        Creation Date:  2027-01-01
        Purpose/Change: Display-mode confirm
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingWriteHost', '', Justification = 'UI confirm writes the prompt to the host in CLI and inline modes.')]
    [CmdletBinding()]
    [OutputType([bool])]
    param (
        [Parameter(Mandatory = $true)]
        [string]$Prompt,

        [Parameter(Mandatory = $false)]
        [ValidateSet('Auto', 'Cli', 'Inline', 'Fullscreen')]
        [string]$DisplayMode = 'Auto',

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
            $mode = Resolve-PstUiDisplayMode -DisplayMode $DisplayMode -NonInteractive:$NonInteractive
            $interactive = (Test-PstUiInteractiveHost) -and -not $NonInteractive
            if ($mode -eq 'Inline') {
                return (Read-PstInlineConfirmCore -Prompt $Prompt -DefaultYes:$DefaultYes)
            }
            if ($mode -eq 'Fullscreen') {
                return (Invoke-PstUiFullscreenSession -Action {
                        param($Theme)
                        Show-PstTuiConfirm -Prompt $Prompt -Theme $Theme
                    })
            }
            return (Read-PstUiCliConfirm -Prompt $Prompt -DefaultYes:$DefaultYes -Interactive:$interactive)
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
