function Measure-PstTuiRender {
    <#
    .SYNOPSIS
        Measures fullscreen versus inline TUI render and key-response cost.

    .DESCRIPTION
        Runs short in-memory timings for fullscreen frame compose, fullscreen menu
        selection updates, and inline menu or progress string generation.
        Console writes are captured in a fake writer so the benchmark does not
        take over the screen. Use the results to compare drawing cost.

    .PARAMETER Iterations
        Timed samples per measurement. Defaults to 12.

    .EXAMPLE
        Measure-PstTuiRender
        Returns timing objects for fullscreen and inline render paths.

    .NOTES
        Version:        1.0
        Author:         numidia
        Creation Date:  2027-01-01
        Purpose/Change: Fullscreen versus inline TUI benchmark
    #>
    [CmdletBinding()]
    [OutputType([PSCustomObject])]
    param (
        [Parameter(Mandatory = $false)]
        [ValidateRange(3, 200)]
        [int]$Iterations = 12
    )

    begin {
        Write-Debug -Message "Begin '$($MyInvocation.MyCommand.Name)' at '$(Get-Date)'"
    }

    process {
        try {
            $theme = Get-PstTuiTheme -Style Terminal -UseVirtualTerminal $false
            $items = @('Menu', 'SubMenu', 'Checkbox', 'Radio', 'Progress', 'Spinner', 'Table', 'Input', 'Confirm', 'Message', 'StatusBar', 'Theme')
            $results = New-Object 'System.Collections.Generic.List[object]'

            $measure = {
                param($Name, $Mode, [scriptblock]$Action)
                1..2 | ForEach-Object { & $Action | Out-Null }
                $samples = New-Object 'System.Collections.Generic.List[double]'
                for ($n = 0; $n -lt $Iterations; $n++) {
                    $watch = [System.Diagnostics.Stopwatch]::StartNew()
                    & $Action | Out-Null
                    $watch.Stop()
                    [void]$samples.Add($watch.Elapsed.TotalMilliseconds)
                }
                $avg = ($samples | Measure-Object -Average).Average
                $min = ($samples | Measure-Object -Minimum).Minimum
                $max = ($samples | Measure-Object -Maximum).Maximum
                return [PSCustomObject]@{
                    Name        = $Name
                    Mode        = $Mode
                    Iterations  = $Iterations
                    AverageMs   = [Math]::Round($avg, 3)
                    MinimumMs   = [Math]::Round($min, 3)
                    MaximumMs   = [Math]::Round($max, 3)
                }
            }

            [void]$results.Add((& $measure 'Fullscreen frame create 79x24' 'Fullscreen' {
                        $null = New-PstTuiFrame -Width 79 -Height 24 -Theme $theme
                    }))

            [void]$results.Add((& $measure 'Fullscreen chrome and menu compose' 'Fullscreen' {
                        $frame = New-PstTuiFrame -Width 79 -Height 24 -Theme $theme
                        $box = @(Format-PstTuiBox -Width 79 -Height 22 -Title 'Showcase' -Box $theme.Box)
                        for ($i = 0; $i -lt $box.Count; $i++) {
                            Set-PstTuiFrameText -Frame $frame -Left 0 -Top $i -Text $box[$i] -ForegroundColor $theme.TitleForeground -BackgroundColor $theme.Background
                        }
                        $lines = @(Format-PstTuiMenu -Item $items -SelectedIndex 0 -Width 74)
                        for ($i = 0; $i -lt $lines.Count; $i++) {
                            Set-PstTuiFrameText -Frame $frame -Left 2 -Top (3 + $i) -Text $lines[$i] -ForegroundColor $theme.TextForeground -BackgroundColor $theme.Background
                        }
                    }))

            $script:PstTuiFrameWriteLog = New-Object System.Collections.ArrayList
            $script:PstTuiPreviousFrame = New-PstTuiFrame -Width 79 -Height 24 -Theme $theme
            $seed = @(Format-PstTuiMenu -Item $items -SelectedIndex 0 -Width 74)
            for ($i = 0; $i -lt $seed.Count; $i++) {
                Set-PstTuiFrameText -Frame $script:PstTuiPreviousFrame -Left 2 -Top (3 + $i) -Text $seed[$i] -ForegroundColor $theme.TextForeground -BackgroundColor $theme.Background
            }

            [void]$results.Add((& $measure 'Fullscreen menu key response' 'Fullscreen' {
                        $next = @(Format-PstTuiMenu -Item $items -SelectedIndex 1 -Width 74)
                        [void](Update-PstTuiMenuSelectionRow -Line $next -PreviousIndex 0 -SelectedIndex 1 -Top 3 -Theme $theme)
                        $back = @(Format-PstTuiMenu -Item $items -SelectedIndex 0 -Width 74)
                        [void](Update-PstTuiMenuSelectionRow -Line $back -PreviousIndex 1 -SelectedIndex 0 -Top 3 -Theme $theme)
                    }))

            $script:PstTuiFrameWriteLog = $null
            Reset-PstTuiFrameHistory

            [void]$results.Add((& $measure 'Inline menu format' 'Inline' {
                        $null = Format-PstInlineMenu -Item $items -SelectedIndex 1 -Title 'Showcase' -Width 74
                    }))

            [void]$results.Add((& $measure 'Inline progress format' 'Inline' {
                        $null = Format-PstInlineProgressLine -Percent 50 -Label 'Working' -Ascii
                    }))

            [void]$results.Add((& $measure 'Inline checkbox format' 'Inline' {
                        $null = Format-PstInlineCheckbox -Item @('Public', 'Private', 'Tests', 'Docs') -Checked @($true, $false, $true, $false) -SelectedIndex 1 -Title 'Select' -Width 60
                    }))

            return [PSCustomObject[]]$results.ToArray()
        }
        catch {
            $script:PstTuiFrameWriteLog = $null
            Reset-PstTuiFrameHistory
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
