function Show-PstInlineTable {
    <#
    .SYNOPSIS
        Shows objects as a table in the current scrollback.

    .DESCRIPTION
        Draws a box table with the terminal's default colours and returns the rows.
        An interactive host waits for a key, then collapses the table to one summary line.
        Non-interactive hosts print a plain table.

    .PARAMETER InputObject
        Rows to display.

    .PARAMETER Property
        Optional property names to include.

    .PARAMETER Title
        Heading above the table.

    .PARAMETER Ascii
        Force ASCII box drawing.

    .PARAMETER NonInteractive
        Print a plain table and return.

    .EXAMPLE
        Show-PstInlineTable -InputObject $rows -Property Name, Amount

    .NOTES
        Version:        1.0
        Author:         numidia
        Creation Date:  2027-01-01
        Purpose/Change: Inline TUI table
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingWriteHost', '', Justification = 'Inline TUI writes a table to the console.')]
    [CmdletBinding()]
    [OutputType([object[]])]
    param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true)]
        [AllowEmptyCollection()]
        [object[]]$InputObject,

        [Parameter(Mandatory = $false)]
        [string[]]$Property,

        [Parameter(Mandatory = $false)]
        [string]$Title = 'Table',

        [Parameter(Mandatory = $false)]
        [switch]$Ascii,

        [Parameter(Mandatory = $false)]
        [switch]$NonInteractive
    )

    begin {
        Write-Debug -Message "Begin '$($MyInvocation.MyCommand.Name)' at '$(Get-Date)'"
        $rows = New-Object 'System.Collections.Generic.List[object]'
    }

    process {
        foreach ($item in @($InputObject)) {
            [void]$rows.Add($item)
        }
    }

    end {
        try {
            if ($NonInteractive -or -not (Test-PstInlineInteractiveHost)) {
                foreach ($line in @(Format-PstUiPlainTable -InputObject $rows.ToArray() -Property $Property)) {
                    Write-Host $line
                }
            }
            else {
                Show-PstInlineTableCore -InputObject $rows.ToArray() -Property $Property -Title $Title -Ascii:$Ascii
            }
            return [object[]]$rows.ToArray()
        }
        catch {
            if ($_.Exception -and $_.Exception.Message) {
                Write-Error "An error occurred: $($_.Exception.Message)"
            }
            else {
                Write-Error 'An error occurred, but no additional information is available.'
            }
        }
        Write-Debug -Message "End '$($MyInvocation.MyCommand.Name)' at '$(Get-Date)'"
    }
}
