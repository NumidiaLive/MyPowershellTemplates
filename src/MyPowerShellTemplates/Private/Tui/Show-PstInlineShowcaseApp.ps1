function Get-PstInlineShowcaseCatalog {
    [CmdletBinding()]
    [OutputType([PSCustomObject[]])]
    param ()

    return @(
        [PSCustomObject]@{ Name = 'Spinner'; Description = 'Fourteen in-place spinner styles on their own lines'; Widget = 'Spinner' }
        [PSCustomObject]@{ Name = 'Progress'; Description = 'Block, smooth, gradient, percent, ETA, bounce, and stacked bars'; Widget = 'Progress' }
        [PSCustomObject]@{ Name = 'TaskList'; Description = 'Installer-style steps that change from spinner to done or failed'; Widget = 'TaskList' }
        [PSCustomObject]@{ Name = 'Menu'; Description = 'Arrow-key selection menu using default colours'; Widget = 'Menu' }
        [PSCustomObject]@{ Name = 'Radio'; Description = 'Single-select radio list'; Widget = 'Radio' }
        [PSCustomObject]@{ Name = 'Checkbox'; Description = 'Multi-select checkbox list'; Widget = 'Checkbox' }
        [PSCustomObject]@{ Name = 'Input'; Description = 'Text input with validation'; Widget = 'Input' }
        [PSCustomObject]@{ Name = 'Confirm'; Description = 'Yes/No confirmation'; Widget = 'Confirm' }
        [PSCustomObject]@{ Name = 'Navigation'; Description = 'Simple nested navigation'; Widget = 'Menu' }
        [PSCustomObject]@{ Name = 'Table'; Description = 'Inline table in the current scrollback'; Widget = 'Table' }
        [PSCustomObject]@{ Name = 'Panel'; Description = 'Key/value details panel'; Widget = 'Panel' }
        [PSCustomObject]@{ Name = 'Message'; Description = 'Info, warning, and error boxes'; Widget = 'Message' }
        [PSCustomObject]@{ Name = 'StatusBar'; Description = 'Single-line status bar'; Widget = 'StatusBar' }
        [PSCustomObject]@{ Name = 'Countdown'; Description = 'Countdown timer on one rewriting line'; Widget = 'Countdown' }
        [PSCustomObject]@{ Name = 'LogTail'; Description = 'Last lines of a live log, rewritten in place'; Widget = 'LogTail' }
        [PSCustomObject]@{ Name = 'Typewriter'; Description = 'Typewriter text effect'; Widget = 'Typewriter' }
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
            $started = Get-Date
            Invoke-PstInlineAnimation -Ticks 18 -IntervalMilliseconds 70 -Summary 'Inline spinners: 14 styles' -Frame {
                param($tick)
                $elapsed = '{0:N1}s' -f ((Get-Date) - $started).TotalSeconds
                Format-PstInlineSpinnerGallery -Index $tick -Elapsed $elapsed -Ascii:$Ascii
            }
        }
        'Progress' {
            Invoke-PstInlineAnimation -Ticks 12 -IntervalMilliseconds 80 -Summary 'Inline progress: 6 styles' -Frame {
                param($tick)
                $percent = [Math]::Min(100, $tick * 10)
                $eta = '{0:N1}s left  {1}/s' -f ((10 - $tick) * 0.08), 12
                @(
                    'Inline progress',
                    (Format-PstInlineProgressVariant -Percent $percent -Style Block -Label 'Block   ' -Ascii:$Ascii),
                    (Format-PstInlineProgressVariant -Percent $percent -Style Smooth -Label 'Smooth  ' -Ascii:$Ascii),
                    (Format-PstInlineProgressVariant -Percent $percent -Style Gradient -Label 'Gradient' -Ascii:$Ascii),
                    (Format-PstInlineProgressVariant -Percent $percent -Style Percent -Label 'Percent ' -Ascii:$Ascii),
                    (Format-PstInlineProgressVariant -Percent $percent -Style Eta -Label 'ETA     ' -Detail $eta -Ascii:$Ascii),
                    (Format-PstInlineProgressVariant -Percent 0 -Style Bounce -Label 'Bounce  ' -Tick $tick -Ascii:$Ascii),
                    (Format-PstInlineProgressVariant -Percent ([Math]::Min(100, $tick * 14)) -Style Block -Label 'Copy    ' -Ascii:$Ascii),
                    (Format-PstInlineProgressVariant -Percent ([Math]::Min(100, $tick * 9)) -Style Smooth -Label 'Build   ' -Ascii:$Ascii)
                )
            }
        }
        'TaskList' {
            $names = @('Restore packages', 'Run tests', 'Publish module', 'Write summary')
            Invoke-PstInlineAnimation -Ticks 16 -IntervalMilliseconds 90 -Summary 'Task list: 3 done, 1 failed' -Frame {
                param($tick)
                $state = @('Pending', 'Pending', 'Pending', 'Pending')
                if ($tick -lt 4) { $state[0] = 'Running' }
                elseif ($tick -lt 8) { $state[0] = 'Done'; $state[1] = 'Running' }
                elseif ($tick -lt 12) { $state[0] = 'Done'; $state[1] = 'Done'; $state[2] = 'Running' }
                else { $state[0] = 'Done'; $state[1] = 'Done'; $state[2] = 'Failed'; $state[3] = 'Done' }
                Format-PstInlineTaskList -Name $names -Status $state -Tick $tick -Ascii:$Ascii
            }
        }
        'Menu' {
            $null = Read-PstInlineMenuCore -Item @('Build module', 'Run tests', 'Open docs') -Title 'Inline menu'
        }
        'Radio' {
            $null = Read-PstInlineRadioCore -Item @('Stable', 'Preview', 'Nightly') -Title 'Release channel'
        }
        'Checkbox' {
            $null = Read-PstInlineCheckboxCore -Item @('Public', 'Private', 'Tests', 'Docs') -Checked @($true, $true, $false, $false) -Title 'Inline checkbox'
        }
        'Input' {
            $null = Read-PstInlineInputCore -Prompt 'Module name' -Default 'MyModule' -Validate {
                param($text)
                return ($text -match '^[A-Za-z][A-Za-z0-9]+$')
            }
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
                    Show-PstInlineStaticBlock -Line @('Nested menus keep a Back item and honour Esc.') -Summary 'Help: nested menus honour Esc'
                }
            }
        }
        'Table' {
            $rows = @(
                [PSCustomObject]@{ Name = 'Accounts'; Amount = 3 }
                [PSCustomObject]@{ Name = 'Budgets'; Amount = 8 }
            )
            Show-PstInlineTableCore -InputObject $rows -Property Name, Amount -Title 'Inline table' -Ascii:$Ascii
        }
        'Panel' {
            $panel = Format-PstInlinePanel -Title 'Build details' -Value @{
                Module  = 'MyPowerShellTemplates'
                Version = '1.6.0'
                Shell   = $PSVersionTable.PSVersion.ToString()
            }
            Show-PstInlineStaticBlock -Line $panel -Summary 'Build details: 3 values'
        }
        'Message' {
            Show-PstInlineMessageCore -Message 'Settings saved.' -Kind Info -Ascii:$Ascii
            Show-PstInlineMessageCore -Message 'Disk space is low.' -Kind Warn -Ascii:$Ascii
            Show-PstInlineMessageCore -Message 'Publish failed.' -Kind Error -Ascii:$Ascii
        }
        'StatusBar' {
            Invoke-PstInlineAnimation -Ticks 12 -IntervalMilliseconds 80 -Summary 'Status: ready' -Frame {
                param($tick)
                @( (Format-PstInlineStatusBar -Text 'Working' -Tick $tick -Ascii:$Ascii) )
            }
        }
        'Countdown' {
            Invoke-PstInlineAnimation -Ticks 4 -IntervalMilliseconds 400 -Summary 'Countdown finished' -Frame {
                param($tick)
                @( (Format-PstInlineCountdown -Remaining (3 - $tick)) )
            }
        }
        'LogTail' {
            $log = New-Object 'System.Collections.Generic.List[string]'
            Invoke-PstInlineAnimation -Ticks 8 -IntervalMilliseconds 120 -Summary 'Log tail: 8 lines' -Frame {
                param($tick)
                [void]$log.Add(('step {0}: copied file {0}' -f ($tick + 1)))
                Format-PstInlineLogTail -Line $log.ToArray() -Count 4
            }
        }
        'Typewriter' {
            $text = 'Inline mode keeps your terminal colours.'
            Invoke-PstInlineAnimation -Ticks ($text.Length + 1) -IntervalMilliseconds 35 -Summary $text -Frame {
                param($tick)
                @( (Format-PstInlineTypewriter -Text $text -Visible $tick) )
            }
        }
        default {
            Write-PstInlineText -Text ("Unknown inline demo: {0}" -f $Name) -NewLine
        }
    }
}

function Show-PstInlineShowcaseFallback {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true)]
        [string]$Name,

        [Parameter(Mandatory = $false)]
        [switch]$Ascii
    )

    switch ($Name) {
        'Spinner' {
            foreach ($line in @(Format-PstInlineSpinnerGallery -Index 0 -Done -Ascii:$Ascii)) {
                Write-Output $line
            }
        }
        'Progress' {
            Write-Output (Format-PstInlineProgressVariant -Percent 100 -Style Block -Label 'Block' -Ascii:$Ascii)
            Write-Output (Format-PstInlineProgressVariant -Percent 100 -Style Smooth -Label 'Smooth' -Ascii:$Ascii)
        }
        'TaskList' {
            foreach ($line in @(Format-PstInlineTaskList -Name @('Restore packages', 'Run tests') -Status @('Done', 'Failed') -Ascii:$Ascii)) {
                Write-Output $line
            }
        }
        default {
            Write-Output ("Inline demo '{0}' needs an interactive console." -f $Name)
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

    if (-not (Test-PstInlineInteractiveHost)) {
        if (-not [string]::IsNullOrWhiteSpace($Demo)) {
            Show-PstInlineShowcaseFallback -Name $Demo -Ascii:$Ascii
            return
        }
        Write-Output 'Show-PstTuiShowcase -Mode Inline requires an interactive console. Use -ListDemos to list demos.'
        return
    }

    if (-not [string]::IsNullOrWhiteSpace($Demo)) {
        Show-PstInlineShowcaseDemo -Name $Demo -Ascii:$Ascii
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
