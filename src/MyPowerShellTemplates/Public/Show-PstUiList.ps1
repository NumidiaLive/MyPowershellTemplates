function Show-PstUiList {
    <#
    .SYNOPSIS
        Displays a list of strings using Cli, Inline, or Fullscreen display.

    .DESCRIPTION
        Writes the list for a person to read and returns the original items.
        Non-interactive hosts write plain text and emit no ANSI sequences.

    .PARAMETER Item
        List labels.

    .PARAMETER Title
        Optional heading.

    .PARAMETER DisplayMode
        Auto, Cli, Inline, or Fullscreen.

    .PARAMETER NonInteractive
        Force plain CLI output.

    .EXAMPLE
        Show-PstUiList -Item @('Accounts', 'Budgets') -Title 'Modules'
        Displays the list and returns the same items.

    .NOTES
        Version:        1.0
        Author:         numidia
        Creation Date:  2027-01-01
        Purpose/Change: Display-mode list
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingWriteHost', '', Justification = 'UI list writes display text to the host.')]
    [CmdletBinding()]
    [OutputType([string[]])]
    param (
        [Parameter(Mandatory = $true)]
        [string[]]$Item,

        [Parameter(Mandatory = $false)]
        [string]$Title = '',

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
            if ($mode -eq 'Fullscreen' -and (Test-PstUiInteractiveHost) -and -not $NonInteractive) {
                $null = Invoke-PstUiFullscreenSession -Action {
                    param($Theme)
                    Show-PstTuiMessage -Message ((@($Item) -join "`n")) -Theme $Theme -Title $(if ($Title) { $Title } else { 'List' })
                }
                return [string[]]@($Item)
            }

            if (-not [string]::IsNullOrWhiteSpace($Title)) {
                Write-Host $Title
            }
            foreach ($entry in @($Item)) {
                Write-Host ('  ' + $entry)
            }
            return [string[]]@($Item)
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
