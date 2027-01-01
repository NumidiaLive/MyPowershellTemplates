function Get-PstInlineShowcaseCatalog {
    [CmdletBinding()]
    [OutputType([PSCustomObject[]])]
    param ()

    return @(
        [PSCustomObject]@{ Name = 'Spinner'; Description = 'Single-line in-place spinner'; Widget = 'Spinner' }
        [PSCustomObject]@{ Name = 'Progress'; Description = 'Single-line in-place progress bar'; Widget = 'Progress' }
        [PSCustomObject]@{ Name = 'Menu'; Description = 'Arrow-key selection menu using default colours'; Widget = 'Menu' }
        [PSCustomObject]@{ Name = 'Checkbox'; Description = 'Multi-select checkbox list'; Widget = 'Checkbox' }
        [PSCustomObject]@{ Name = 'Confirm'; Description = 'Yes/No confirmation'; Widget = 'Confirm' }
        [PSCustomObject]@{ Name = 'Navigation'; Description = 'Simple nested navigation'; Widget = 'Menu' }
    )
}

function Show-PstInlineShowcaseDemo {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true)]
        [string]$Name,

        [Parameter(Mandatory = $false)]
        [switch]$Ascii
    )

    switch ($Name) {
        'Spinner' {
            Write-PstInlineSpinnerCore -Label 'Inline spinner' -DurationMilliseconds 960 -Ascii:$Ascii
        }
        'Progress' {
            for ($percent = 0; $percent -le 100; $percent += 10) {
                Write-PstInlineProgressCore -Percent $percent -Label 'Inline progress' -Ascii:$Ascii
                Start-Sleep -Milliseconds 80
            }
        }
        'Menu' {
            $null = Read-PstInlineMenuCore -Item @('Build module', 'Run tests', 'Open docs') -Title 'Inline menu'
        }
        'Checkbox' {
            $null = Read-PstInlineCheckboxCore -Item @('Public', 'Private', 'Tests', 'Docs') -Checked @($true, $true, $false, $false) -Title 'Inline checkbox'
        }
        'Confirm' {
            $null = Read-PstInlineConfirmCore -Prompt 'Continue with the inline showcase?'
        }
        'Navigation' {
            $running = $true
            while ($running) {
                $choice = Read-PstInlineMenuCore -Item @('Tools', 'Help', 'Back') -Title 'Inline navigation'
                if ($choice -lt 0 -or $choice -eq 2) {
                    $running = $false
                }
                elseif ($choice -eq 0) {
                    $null = Read-PstInlineMenuCore -Item @('Format', 'Analyze', 'Back') -Title 'Tools'
                }
                else {
                    Write-PstInlineText -Text 'Nested menus keep a Back item and honour Esc.' -NewLine
                }
            }
        }
        default {
            Write-PstInlineText -Text ("Unknown inline demo: {0}" -f $Name) -NewLine
        }
    }
}

function Invoke-PstInlineShowcase {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $false)]
        [string]$Demo,

        [Parameter(Mandatory = $false)]
        [switch]$Ascii
    )

    $catalog = @(Get-PstInlineShowcaseCatalog)
    $names = @($catalog.Name)

    if (-not [string]::IsNullOrWhiteSpace($Demo)) {
        Show-PstInlineShowcaseDemo -Name $Demo -Ascii:$Ascii
        return
    }

    if (-not (Test-PstInlineInteractiveHost)) {
        Write-Output 'Show-PstTuiShowcase -Mode Inline requires an interactive console. Use -ListDemos to list demos.'
        return
    }

    $running = $true
    while ($running) {
        $labels = @()
        foreach ($item in $catalog) {
            $labels += ('{0,-12} {1}' -f $item.Name, $item.Description)
        }
        $labels += 'Quit'
        $choice = Read-PstInlineMenuCore -Item $labels -Title 'Inline TUI showcase'
        if ($choice -lt 0 -or $choice -eq ($labels.Count - 1)) {
            $running = $false
        }
        else {
            Show-PstInlineShowcaseDemo -Name $names[$choice] -Ascii:$Ascii
        }
    }
}
