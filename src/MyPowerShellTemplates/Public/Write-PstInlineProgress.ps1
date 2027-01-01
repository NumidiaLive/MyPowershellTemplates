function Write-PstInlineProgress {
    <#
    .SYNOPSIS
        Draws a progress bar on a single console line.

    .DESCRIPTION
        Rewrites one line in place with a determinate progress bar.
        Uses the terminal's default colours. Call repeatedly as work advances.
        The line completes when -Percent is 100 or -Completed is set.
        Non-interactive hosts print the current bar as a normal line.

    .PARAMETER Percent
        Completion from 0 to 100.

    .PARAMETER Label
        Optional text printed before the bar.

    .PARAMETER Completed
        Finish the line even if Percent is below 100.

    .PARAMETER Ascii
        Force the classic ASCII bar.

    .EXAMPLE
        0..10 | ForEach-Object { Write-PstInlineProgress -Percent ($_ * 10) -Label 'Copying' }
        Updates one progress line until it reaches 100 percent.

    .NOTES
        Version:        1.0
        Author:         numidia
        Creation Date:  2027-01-01
        Purpose/Change: Inline TUI progress bar
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingWriteHost', '', Justification = 'Inline TUI writes an in-place progress bar to the console.')]
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true)]
        [int]$Percent,

        [Parameter(Mandatory = $false)]
        [string]$Label = '',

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
            if ($NonInteractive) {
                Write-Host (Format-PstInlineProgressLine -Percent $Percent -Label $Label -Ascii:$Ascii)
                return
            }
            Write-PstInlineProgressCore -Percent $Percent -Label $Label -Completed:$Completed -Ascii:$Ascii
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
