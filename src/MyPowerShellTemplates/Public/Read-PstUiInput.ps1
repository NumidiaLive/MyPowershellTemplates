function Read-PstUiInput {
    <#
    .SYNOPSIS
        Reads a line of text using Cli, Inline, or Fullscreen display.

    .DESCRIPTION
        Non-interactive hosts return -Default. Inline mode rewrites the prompt in place.
        Fullscreen uses the same inline editor, because the fullscreen layer has no separate text field.

    .PARAMETER Prompt
        Question text.

    .PARAMETER Default
        Value returned when the host is not interactive, and the initial inline value.

    .PARAMETER Validate
        Optional script block that returns $true when the text is valid.

    .PARAMETER DisplayMode
        Auto, Cli, Inline, or Fullscreen.

    .PARAMETER NonInteractive
        Return -Default without prompting.

    .EXAMPLE
        Read-PstUiInput -Prompt 'Module name' -Default 'MyModule' -DisplayMode Inline

    .NOTES
        Version:        1.0
        Author:         numidia
        Creation Date:  2027-01-01
        Purpose/Change: Display-mode text input
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingWriteHost', '', Justification = 'UI input writes the prompt to the host.')]
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $true)]
        [string]$Prompt,

        [Parameter(Mandatory = $false)]
        [string]$Default = '',

        [Parameter(Mandatory = $false)]
        [scriptblock]$Validate,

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
            if ($mode -eq 'Inline' -or $mode -eq 'Fullscreen') {
                return (Read-PstInlineInputCore -Prompt $Prompt -Default $Default -Validate $Validate)
            }
            return (Read-PstUiCliInput -Prompt $Prompt -Default $Default -Validate $Validate -Interactive:$interactive)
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
