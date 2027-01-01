function Get-PstUiCapability {
    <#
    .SYNOPSIS
        Reports what the current host can show and the recommended UI display mode.

    .DESCRIPTION
        Returns a capability object with Interactive, Redirected, VirtualTerminal,
        SupportsCli, SupportsInline, SupportsFullscreen, and RecommendedMode.
        Auto mode on the Read-PstUi* and Write-PstUi* commands uses RecommendedMode.
        Redirected streams, CI, `-NonInteractive`, and non-console hosts recommend Cli.
        A real console started with `-Command` or `-NoExit -Command` stays interactive.

    .EXAMPLE
        Get-PstUiCapability
        Shows whether this host can run inline or fullscreen UI.

    .NOTES
        Version:        1.0
        Author:         numidia
        Creation Date:  2027-01-01
        Purpose/Change: Public UI capability helper
    #>
    [CmdletBinding()]
    [OutputType([PSCustomObject])]
    param ()

    begin {
        Write-Debug -Message "Begin '$($MyInvocation.MyCommand.Name)' at '$(Get-Date)'"
    }

    process {
        try {
            return (Get-PstUiCapabilityCore)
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
