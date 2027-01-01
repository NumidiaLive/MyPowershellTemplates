function Write-PstUiProgress {
    <#
    .SYNOPSIS
        Shows a progress bar using Cli, Inline, or Fullscreen display.

    .DESCRIPTION
        Inline mode rewrites one line. Fullscreen draws a progress frame.
        CLI and non-interactive hosts write one plain status line.
        Returns a status object. Non-interactive output contains no ANSI sequences.

    .PARAMETER Percent
        Completion from 0 to 100.

    .PARAMETER Label
        Optional text before the bar.

    .PARAMETER DisplayMode
        Auto, Cli, Inline, or Fullscreen.

    .PARAMETER Completed
        Finish the line even if Percent is below 100.

    .PARAMETER Ascii
        Force the classic ASCII bar.

    .PARAMETER NonInteractive
        Force the plain CLI path.

    .EXAMPLE
        Write-PstUiProgress -Percent 40 -Label 'Copying' -DisplayMode Inline
        Updates the progress display and returns a status object.

    .NOTES
        Version:        1.0
        Author:         numidia
        Creation Date:  2027-01-01
        Purpose/Change: Display-mode progress
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingWriteHost', '', Justification = 'UI progress writes status text to the host.')]
    [CmdletBinding()]
    [OutputType([PSCustomObject])]
    param (
        [Parameter(Mandatory = $true)]
        [int]$Percent,

        [Parameter(Mandatory = $false)]
        [string]$Label = '',

        [Parameter(Mandatory = $false)]
        [ValidateSet('Auto', 'Cli', 'Inline', 'Fullscreen')]
        [string]$DisplayMode = 'Auto',

        [Parameter(Mandatory = $false)]
        [switch]$Completed,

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
            $line = Format-PstInlineProgressLine -Percent $Percent -Label $Label -Ascii:$Ascii
            if ($mode -eq 'Inline') {
                Write-PstInlineProgressCore -Percent $Percent -Label $Label -Completed:$Completed -Ascii:$Ascii
            }
            elseif ($mode -eq 'Fullscreen') {
                $null = Invoke-PstUiFullscreenSession -Action {
                    param($Theme)
                    Show-PstTuiFrameChrome -Theme $Theme -Title 'Progress' -Breadcrumb $Label -StatusHint 'Please wait'
                    Write-PstTuiAt -Left 2 -Top 4 -Text $line -ForegroundColor $Theme.AccentForeground -BackgroundColor $Theme.Background -UseVirtualTerminal $Theme.UseVirtualTerminal
                    [void](Complete-PstTuiFrame)
                }
            }
            else {
                Write-Host $line
            }

            return [PSCustomObject]@{
                Label       = $Label
                Percent     = $Percent
                DisplayMode = $mode
                Completed   = ([bool]$Completed -or $Percent -ge 100)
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
