function Show-PstUiTable {
    <#
    .SYNOPSIS
        Displays objects as a table using Cli, Inline, or Fullscreen display.

    .DESCRIPTION
        Writes a plain table and returns the original objects. Non-interactive
        hosts emit tab-separated plain text and no ANSI sequences.

    .PARAMETER InputObject
        Rows to display.

    .PARAMETER Property
        Optional property names to include.

    .PARAMETER Title
        Optional heading.

    .PARAMETER DisplayMode
        Auto, Cli, Inline, or Fullscreen.

    .PARAMETER NonInteractive
        Force plain CLI output.

    .EXAMPLE
        Show-PstUiTable -InputObject $rows -Property Name, Amount
        Displays the table and returns $rows.

    .NOTES
        Version:        1.0
        Author:         numidia
        Creation Date:  2027-01-01
        Purpose/Change: Display-mode table
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingWriteHost', '', Justification = 'UI table writes display text to the host.')]
    [CmdletBinding()]
    [OutputType([object[]])]
    param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true)]
        [AllowEmptyCollection()]
        [object[]]$InputObject,

        [Parameter(Mandatory = $false)]
        [string[]]$Property,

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
        $rows = New-Object 'System.Collections.Generic.List[object]'
    }

    process {
        foreach ($item in @($InputObject)) {
            [void]$rows.Add($item)
        }
    }

    end {
        try {
            $mode = Resolve-PstUiDisplayMode -DisplayMode $DisplayMode -NonInteractive:$NonInteractive
            $lines = @(Format-PstUiPlainTable -InputObject $rows.ToArray() -Property $Property)
            if ($mode -eq 'Fullscreen' -and (Test-PstUiInteractiveHost) -and -not $NonInteractive) {
                $null = Invoke-PstUiFullscreenSession -Action {
                    param($Theme)
                    Show-PstTuiMessage -Message ($lines -join "`n") -Theme $Theme -Title $(if ($Title) { $Title } else { 'Table' })
                }
            }
            else {
                if (-not [string]::IsNullOrWhiteSpace($Title)) {
                    Write-Host $Title
                }
                foreach ($line in $lines) {
                    Write-Host $line
                }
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
