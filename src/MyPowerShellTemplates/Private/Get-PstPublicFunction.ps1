function Get-PstPublicFunction {
    <#
    .SYNOPSIS
        Returns the public functions available in this module as selectable menu items.

    .DESCRIPTION
        Scans the module Public directory for exported PowerShell functions, reads their
        comment-based help synopsis, and returns a sorted list of PSCustomObjects with
        Name and Synopsis properties. Utility and selector functions are excluded so only
        template-generating functions are surfaced to the TUI menu.

    .EXAMPLE
        Get-PstPublicFunction

        Returns an array of PSCustomObjects with Name and Synopsis for each public
        template function.

    .OUTPUTS
        PSCustomObject[]
        Each object has:
          Name     [string]  - function name
          Synopsis [string]  - brief description from comment-based help

    .NOTES
        Version:        1.0
        Author:         numidia
        Creation Date:  2026-04-10
        Purpose/Change: Replaced stub implementation with real function discovery
    #>
    [CmdletBinding()]
    [OutputType([PSCustomObject[]])]
    param ()

    begin {
        Write-Debug -Message "Begin '$($MyInvocation.MyCommand.Name)' at '$(Get-Date)'"

        # Selector, mode helpers, and New-PstModuleManifest. The manifest command's
        # defaults rewrite this module's own .psm1 and .psd1, so it is not a menu item.
        $excludedFunctions = @(
            'Open-PstTuiFunctionSelector',
            'Open-PstGuiFunctionSelector',
            'Show-PstTuiShowcase',
            'Get-PstAutomationMode',
            'Set-PstAutomationMode',
            'New-PstModuleManifest',
            'Read-PstInlineMenu',
            'Read-PstInlineCheckbox',
            'Read-PstInlineConfirm',
            'Write-PstInlineSpinner',
            'Write-PstInlineProgress',
            'Measure-PstTuiRender',
            'Get-PstUiCapability',
            'Read-PstUiMenu',
            'Read-PstUiCheckbox',
            'Read-PstUiConfirm',
            'Show-PstUiList',
            'Show-PstUiTable',
            'Write-PstUiSpinner',
            'Write-PstUiProgress'
        )
    }

    process {
        try {
            $publicFiles = Get-ChildItem -Path $Script:PublicPath -Filter '*.ps1' -File |
                Where-Object { $excludedFunctions -notcontains $_.BaseName }

            $functions = foreach ($file in $publicFiles) {
                $helpInfo = Get-Help -Name $file.BaseName -ErrorAction SilentlyContinue
                $synopsis = if ($helpInfo -and $helpInfo.Synopsis) {
                    $helpInfo.Synopsis.Trim()
                }
                else {
                    '(no synopsis available)'
                }

                [PSCustomObject]@{
                    Name     = $file.BaseName
                    Synopsis = $synopsis
                }
            }

            Write-Output ($functions | Sort-Object -Property Name)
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
