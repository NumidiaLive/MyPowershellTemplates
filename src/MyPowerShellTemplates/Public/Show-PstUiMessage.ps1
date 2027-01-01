function Show-PstUiMessage {
    <#
    .SYNOPSIS
        Shows an info, warning, or error message using Cli, Inline, or Fullscreen display.

    .DESCRIPTION
        Non-interactive hosts write the message as plain text and emit no ANSI sequences.

    .PARAMETER Message
        Text to show.

    .PARAMETER Kind
        Info, Warn, or Error.

    .PARAMETER DisplayMode
        Auto, Cli, Inline, or Fullscreen.

    .PARAMETER Ascii
        Force ASCII box drawing in inline mode.

    .PARAMETER NonInteractive
        Write plain text and return.

    .EXAMPLE
        Show-PstUiMessage -Message 'Settings saved.' -Kind Info -DisplayMode Inline

    .NOTES
        Version:        1.0
        Author:         numidia
        Creation Date:  2027-01-01
        Purpose/Change: Display-mode message
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingWriteHost', '', Justification = 'UI message writes display text to the host.')]
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true)]
        [string]$Message,

        [Parameter(Mandatory = $false)]
        [ValidateSet('Info', 'Warn', 'Error')]
        [string]$Kind = 'Info',

        [Parameter(Mandatory = $false)]
        [ValidateSet('Auto', 'Cli', 'Inline', 'Fullscreen')]
        [string]$DisplayMode = 'Auto',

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
                Show-PstInlineMessage -Message $Message -Kind $Kind -Ascii:$Ascii
                return
            }
            if ($mode -eq 'Fullscreen') {
                $null = Invoke-PstUiFullscreenSession -Action {
                    param($Theme)
                    Show-PstTuiMessage -Message $Message -Theme $Theme -Title $Kind
                }
                return
            }
            Write-Host ('{0}: {1}' -f $Kind.ToUpperInvariant(), $Message)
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
