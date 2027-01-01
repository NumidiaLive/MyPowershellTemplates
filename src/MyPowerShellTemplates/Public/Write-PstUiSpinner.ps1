function Write-PstUiSpinner {
    <#
    .SYNOPSIS
        Shows a busy spinner using Cli, Inline, or Fullscreen display.

    .DESCRIPTION
        Inline and fullscreen modes animate in place when the host is interactive.
        CLI and non-interactive hosts write one plain status line and return.
        The command returns a status object and emits no ANSI when not interactive.

    .PARAMETER Label
        Status text.

    .PARAMETER DisplayMode
        Auto, Cli, Inline, or Fullscreen.

    .PARAMETER DurationMilliseconds
        Animation length when -ScriptBlock is omitted.

    .PARAMETER ScriptBlock
        Optional work to run while the spinner is shown.

    .PARAMETER Ascii
        Force ASCII frames.

    .PARAMETER NonInteractive
        Force the plain CLI path.

    .EXAMPLE
        Write-PstUiSpinner -Label 'Loading' -DisplayMode Inline
        Animates a spinner, then returns a completed status object.

    .NOTES
        Version:        1.0
        Author:         numidia
        Creation Date:  2027-01-01
        Purpose/Change: Display-mode spinner
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingWriteHost', '', Justification = 'UI spinner writes status text to the host.')]
    [CmdletBinding()]
    [OutputType([PSCustomObject])]
    param (
        [Parameter(Mandatory = $false)]
        [string]$Label = 'Working...',

        [Parameter(Mandatory = $false)]
        [ValidateSet('Auto', 'Cli', 'Inline', 'Fullscreen')]
        [string]$DisplayMode = 'Auto',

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
            $mode = Resolve-PstUiDisplayMode -DisplayMode $DisplayMode -NonInteractive:$NonInteractive
            if ($mode -eq 'Inline') {
                Write-PstInlineSpinnerCore -Label $Label -DurationMilliseconds $DurationMilliseconds -ScriptBlock $ScriptBlock -Ascii:$Ascii
            }
            elseif ($mode -eq 'Fullscreen') {
                $null = Invoke-PstUiFullscreenSession -Action {
                    param($Theme)
                    Show-PstTuiFrameChrome -Theme $Theme -Title 'Working' -Breadcrumb $Label -StatusHint 'Please wait'
                    Show-PstTuiBusy -Message $Label -Tick 0 -Theme $Theme
                    [void](Complete-PstTuiFrame)
                    if ($ScriptBlock) {
                        & $ScriptBlock
                    }
                    else {
                        Start-Sleep -Milliseconds $DurationMilliseconds
                    }
                }
            }
            else {
                Write-Host (Format-PstInlineSpinnerLine -Index 0 -Label $Label -Done -Ascii:$Ascii)
                if ($ScriptBlock) {
                    & $ScriptBlock
                }
            }

            return [PSCustomObject]@{
                Label       = $Label
                DisplayMode = $mode
                Completed   = $true
            }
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
