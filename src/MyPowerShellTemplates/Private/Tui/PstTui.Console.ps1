# Console I/O for the TUI layer. Always restore state with Restore-PstTuiConsoleState.

$script:PstTuiSessionState = $null
$script:PstTuiConsoleWriteLog = $null

function Test-PstTuiInteractiveHost {
    [CmdletBinding()]
    [OutputType([bool])]
    param ()

    if ($env:CI -eq 'true' -or $env:GITHUB_ACTIONS -eq 'true') {
        return $false
    }
    if (-not [Environment]::UserInteractive) {
        return $false
    }
    try {
        if ([Console]::IsInputRedirected -or [Console]::IsOutputRedirected) {
            return $false
        }
    }
    catch {
        return $false
    }
    try {
        $width = [Console]::WindowWidth
        $height = [Console]::WindowHeight
        if ($width -gt 0 -and $width -lt 40) {
            return $false
        }
        if ($height -gt 0 -and $height -lt 12) {
            return $false
        }
    }
    catch {
        return $false
    }
    return $true
}

function Test-PstTuiVirtualTerminal {
    [CmdletBinding()]
    [OutputType([bool])]
    param ()

    try {
        if ($Host.UI.PSObject.Properties.Name -contains 'SupportsVirtualTerminal') {
            return [bool]$Host.UI.SupportsVirtualTerminal
        }
    }
    catch {
        return $false
    }
    return $false
}

function Test-PstTuiTrueColor {
    [CmdletBinding()]
    [OutputType([bool])]
    param ()

    if (-not (Test-PstTuiVirtualTerminal)) {
        return $false
    }
    if ($env:COLORTERM -match 'truecolor|24bit') {
        return $true
    }
    if ($env:WT_SESSION) {
        return $true
    }
    if ($env:TERM_PROGRAM -eq 'vscode' -or $env:TERM_PROGRAM -eq 'iTerm.app' -or $env:TERM_PROGRAM -eq 'Apple_Terminal') {
        return $true
    }
    return $false
}

function Save-PstTuiConsoleState {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param ()

    $saved = @{
        ForegroundColor         = [ConsoleColor]::Gray
        BackgroundColor         = [ConsoleColor]::Black
        CursorVisible           = $true
        CursorLeft              = 0
        CursorTop               = 0
        TreatControlCAsInput    = $false
        UsedAlternateBuffer     = $false
        UsedVirtualTerminal     = $false
        UsedSynchronizedOutput  = $false
        PaintedSolidBackground  = $false
        OutputEncoding          = $null
        PipelineOutputEncoding  = $null
    }

    try { $saved.ForegroundColor = [Console]::ForegroundColor } catch { $saved.ForegroundColor = [ConsoleColor]::Gray }
    try { $saved.BackgroundColor = [Console]::BackgroundColor } catch { $saved.BackgroundColor = [ConsoleColor]::Black }
    try { $saved.CursorVisible = [Console]::CursorVisible } catch { $saved.CursorVisible = $true }
    try { $saved.CursorLeft = [Console]::CursorLeft } catch { $saved.CursorLeft = 0 }
    try { $saved.CursorTop = [Console]::CursorTop } catch { $saved.CursorTop = 0 }
    try { $saved.TreatControlCAsInput = [Console]::TreatControlCAsInput } catch { $saved.TreatControlCAsInput = $false }
    try { $saved.OutputEncoding = [Console]::OutputEncoding } catch { $saved.OutputEncoding = $null }
    try { $saved.PipelineOutputEncoding = $OutputEncoding } catch { $saved.PipelineOutputEncoding = $null }
    return $saved
}

function Enable-PstTuiUtf8Output {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Switches console output encoding for the current TUI session and does not change system state.')]
    [CmdletBinding()]
    [OutputType([bool])]
    param ()

    try {
        $utf8 = New-Object System.Text.UTF8Encoding $false
        [Console]::OutputEncoding = $utf8
        try {
            Set-Variable -Name OutputEncoding -Value $utf8 -Scope Global -ErrorAction Stop
        }
        catch {
            Write-Debug 'Pipeline OutputEncoding switch skipped.'
        }
        return $true
    }
    catch {
        Write-Debug 'UTF-8 output encoding switch skipped.'
        return $false
    }
}

function Restore-PstTuiConsoleState {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingWriteHost', '', Justification = 'TUI restore writes VT sequences directly to the console.')]
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $false)]
        [hashtable]$SavedState
    )

    if ($null -eq $SavedState) {
        $SavedState = @{
            ForegroundColor         = [ConsoleColor]::Gray
            BackgroundColor         = [ConsoleColor]::Black
            CursorVisible           = $true
            CursorLeft              = 0
            CursorTop               = 0
            TreatControlCAsInput    = $false
            UsedAlternateBuffer     = $false
            UsedVirtualTerminal     = $false
            UsedSynchronizedOutput  = $false
            PaintedSolidBackground  = $false
            OutputEncoding          = $null
            PipelineOutputEncoding  = $null
        }
    }

    $esc = [char]27
    $sequence = New-Object System.Text.StringBuilder
    $useVt = $false
    if ($SavedState.ContainsKey('UsedVirtualTerminal') -and $SavedState.UsedVirtualTerminal) {
        $useVt = $true
    }
    if ($SavedState.ContainsKey('UsedSynchronizedOutput') -and $SavedState.UsedSynchronizedOutput) {
        [void]$sequence.Append(('{0}[?2026l' -f $esc))
    }
    elseif ($useVt) {
        [void]$sequence.Append(('{0}[?2026l' -f $esc))
    }
    if ($useVt) {
        [void]$sequence.Append(('{0}[0m' -f $esc))
        if ($SavedState.ContainsKey('UsedAlternateBuffer') -and $SavedState.UsedAlternateBuffer) {
            [void]$sequence.Append(('{0}[?1049l' -f $esc))
        }
        [void]$sequence.Append(('{0}[?25h' -f $esc))
    }

    $exitText = $sequence.ToString()
    $clearAfter = -not $useVt

    if ($null -ne $script:PstTuiConsoleWriteLog) {
        [void]$script:PstTuiConsoleWriteLog.Add([PSCustomObject]@{
                Kind              = 'Exit'
                Sequence          = $exitText
                ForegroundColor   = $SavedState.ForegroundColor
                BackgroundColor   = $SavedState.BackgroundColor
                CursorVisible     = [bool]$SavedState.CursorVisible
                Cleared           = $clearAfter
                UsedAlternateBuffer = [bool]$SavedState.UsedAlternateBuffer
                OutputEncoding    = $(if ($SavedState.ContainsKey('OutputEncoding')) { $SavedState.OutputEncoding } else { $null })
            })
    }

    if ($null -ne $script:PstTuiConsoleWriteLog) {
        return
    }

    if ($useVt -and -not [string]::IsNullOrEmpty($exitText)) {
        try {
            [Console]::Write($exitText)
        }
        catch {
            Write-Debug 'VT restore skipped.'
        }
    }

    try { [Console]::TreatControlCAsInput = [bool]$SavedState.TreatControlCAsInput } catch { Write-Debug 'TreatControlCAsInput restore skipped.' }
    try { [Console]::ForegroundColor = $SavedState.ForegroundColor } catch {
        try { [Console]::ResetColor() } catch { Write-Debug 'Foreground restore skipped.' }
    }
    try { [Console]::BackgroundColor = $SavedState.BackgroundColor } catch {
        try { [Console]::ResetColor() } catch { Write-Debug 'Background restore skipped.' }
    }
    try { [Console]::CursorVisible = [bool]$SavedState.CursorVisible } catch { Write-Debug 'Cursor restore skipped.' }
    if ($SavedState.ContainsKey('OutputEncoding') -and $null -ne $SavedState.OutputEncoding) {
        try { [Console]::OutputEncoding = $SavedState.OutputEncoding } catch { Write-Debug 'OutputEncoding restore skipped.' }
    }
    if ($SavedState.ContainsKey('PipelineOutputEncoding') -and $null -ne $SavedState.PipelineOutputEncoding) {
        try { Set-Variable -Name OutputEncoding -Value $SavedState.PipelineOutputEncoding -Scope Global -ErrorAction Stop } catch { Write-Debug 'Pipeline OutputEncoding restore skipped.' }
    }

    if ($clearAfter) {
        try {
            [Console]::ForegroundColor = $SavedState.ForegroundColor
            [Console]::BackgroundColor = $SavedState.BackgroundColor
            [Console]::Clear()
        }
        catch {
            Write-Debug 'Background clear skipped.'
        }
    }
    elseif ($useVt) {
        try {
            if ($SavedState.ContainsKey('CursorLeft') -and $SavedState.ContainsKey('CursorTop')) {
                [Console]::SetCursorPosition([int]$SavedState.CursorLeft, [int]$SavedState.CursorTop)
            }
        }
        catch {
            Write-Debug 'Cursor position restore skipped.'
        }
    }
}

function Get-PstTuiWindowSize {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param ()

    $width = 80
    $height = 24
    try {
        if ([Console]::WindowWidth -gt 20) { $width = [Console]::WindowWidth }
        if ([Console]::WindowHeight -gt 10) { $height = [Console]::WindowHeight }
    }
    catch {
        $width = 80
        $height = 24
    }
    return @{ Width = $width; Height = $height }
}

function Write-PstTuiAt {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingWriteHost', '', Justification = 'TUI rendering writes positioned console output.')]
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true)]
        [int]$Left,

        [Parameter(Mandatory = $true)]
        [int]$Top,

        [Parameter(Mandatory = $false)]
        [AllowEmptyString()]
        [string]$Text,

        [Parameter(Mandatory = $false)]
        [string]$AnsiPrefix = '',

        [Parameter(Mandatory = $false)]
        [ConsoleColor]$ForegroundColor = [ConsoleColor]::Gray,

        [Parameter(Mandatory = $false)]
        [ConsoleColor]$BackgroundColor = [ConsoleColor]::Black,

        [Parameter(Mandatory = $false)]
        [bool]$UseVirtualTerminal = $false,

        [Parameter(Mandatory = $false)]
        [switch]$KeepBackground
    )

    if ($null -eq $Text) { $Text = '' }

    if ($null -ne $script:PstTuiActiveFrame) {
        $bg = $BackgroundColor
        if ($script:PstTuiActiveFrame.PreserveBackground -and -not $KeepBackground) {
            $bg = $null
        }
        if ($KeepBackground) {
            Set-PstTuiFrameText -Frame $script:PstTuiActiveFrame -Left $Left -Top $Top -Text $Text -ForegroundColor $ForegroundColor -BackgroundColor $bg -AnsiPrefix $AnsiPrefix -KeepBackground
        }
        else {
            Set-PstTuiFrameText -Frame $script:PstTuiActiveFrame -Left $Left -Top $Top -Text $Text -ForegroundColor $ForegroundColor -BackgroundColor $bg -AnsiPrefix $AnsiPrefix
        }
        return
    }

    $size = Get-PstTuiWindowSize
    if ($Top -lt 0 -or $Top -ge $size.Height) { return }
    if ($Left -lt 0) { $Left = 0 }
    if ($Left -ge ($size.Width - 1)) { return }

    $max = ($size.Width - 1) - $Left
    if ($Text.Length -gt $max) {
        $Text = $Text.Substring(0, $max)
    }

    try {
        if ($UseVirtualTerminal) {
            $esc = [char]27
            $reset = ''
            if (Test-PstTuiPowerShell7) {
                $psStyle = Get-Variable -Name PSStyle -ErrorAction SilentlyContinue
                if ($psStyle -and $psStyle.Value) {
                    $reset = [string]$psStyle.Value.Reset
                }
            }
            [Console]::Write(('{0}[{1};{2}H{3}{4}{5}' -f $esc, ($Top + 1), ($Left + 1), $AnsiPrefix, $Text, $reset))
        }
        else {
            [Console]::SetCursorPosition($Left, $Top)
            [Console]::ForegroundColor = $ForegroundColor
            if ($KeepBackground -or -not ($script:PstTuiSessionState -and $script:PstTuiSessionState.PreserveBackground)) {
                [Console]::BackgroundColor = $BackgroundColor
            }
            [Console]::Write($Text)
        }
    }
    catch {
        Write-Debug ("Console write skipped: {0}" -f $_.Exception.Message)
    }
}

function Clear-PstTuiScreen {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingWriteHost', '', Justification = 'TUI clear writes VT sequences directly to the console.')]
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $false)]
        [bool]$UseVirtualTerminal = $false
    )

    if ($UseVirtualTerminal) {
        try {
            $esc = [char]27
            [Console]::Write(('{0}[2J{0}[H' -f $esc))
            return
        }
        catch {
            Write-Debug 'VT clear skipped.'
        }
    }

    $size = Get-PstTuiWindowSize
    $blank = ' ' * ($size.Width - 1)
    for ($row = 0; $row -lt $size.Height; $row++) {
        Write-PstTuiAt -Left 0 -Top $row -Text $blank -UseVirtualTerminal $false
    }
}

function Write-PstTuiFrameRun {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingWriteHost', '', Justification = 'TUI frame flush writes positioned console output.')]
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $false)]
        [AllowEmptyCollection()]
        [object[]]$Run,

        [Parameter(Mandatory = $false)]
        [hashtable]$Theme,

        [Parameter(Mandatory = $false)]
        [switch]$FullRedraw
    )

    $null = $FullRedraw
    if ($null -eq $Run -or @($Run).Count -eq 0) {
        if ($null -ne $script:PstTuiFrameWriteLog) {
            [void]$script:PstTuiFrameWriteLog.Add([PSCustomObject]@{ Kind = 'None'; Count = 0 })
        }
        return
    }

    if ($null -ne $script:PstTuiFrameWriteLog) {
        foreach ($item in @($Run)) {
            [void]$script:PstTuiFrameWriteLog.Add($item)
        }
        return
    }

    $useVt = $false
    $preserve = $false
    if ($Theme) {
        if ($Theme.ContainsKey('UseVirtualTerminal')) { $useVt = [bool]$Theme.UseVirtualTerminal }
        if ($Theme.ContainsKey('PreserveBackground')) { $preserve = [bool]$Theme.PreserveBackground }
    }

    $esc = [char]27
    $syncStart = ''
    $syncEnd = ''
    if ($useVt) {
        $syncStart = '{0}[?2026h' -f $esc
        $syncEnd = '{0}[?2026l' -f $esc
    }

    $builder = New-Object System.Text.StringBuilder
    [void]$builder.Append($syncStart)

    try {
        if ($useVt) {
            $reset = '{0}[0m' -f $esc
            if ($Theme -and $Theme.ContainsKey('ResetAnsi') -and -not [string]::IsNullOrEmpty([string]$Theme.ResetAnsi)) {
                $reset = [string]$Theme.ResetAnsi
            }
            $defaultBg = ''
            if ($preserve) {
                $defaultBg = '{0}[49m' -f $esc
            }
            elseif ($Theme -and $Theme.ContainsKey('Style') -and $Theme.Style -eq 'Classic') {
                $defaultBg = '{0}[44m' -f $esc
            }
            foreach ($item in @($Run)) {
                [void]$builder.Append(('{0}[{1};{2}H{3}{4}{5}{6}' -f $esc, ($item.Top + 1), ($item.Left + 1), $defaultBg, $item.Ansi, $item.Text, $reset))
            }
            [void]$builder.Append($syncEnd)
            [Console]::Write($builder.ToString())
        }
        else {
            $lastFg = $null
            $lastBg = $null
            $rowBuilder = New-Object System.Text.StringBuilder
            $rowLeft = -1
            $rowTop = -1
            foreach ($item in @($Run)) {
                $fg = $item.Fg
                $bg = $item.Bg
                if ($null -eq $bg -and $preserve -and $Theme -and $Theme.ContainsKey('HostBackground')) {
                    $bg = $Theme.HostBackground
                }
                $samePaint = ($null -ne $lastFg) -and ([string]$fg -eq [string]$lastFg) -and ([string]$bg -eq [string]$lastBg)
                $continues = ($rowTop -eq [int]$item.Top) -and ($rowLeft -ge 0) -and (([int]$item.Left) -eq ($rowLeft + $rowBuilder.Length))
                if (-not ($samePaint -and $continues)) {
                    if ($rowTop -ge 0 -and $rowBuilder.Length -gt 0) {
                        [Console]::SetCursorPosition($rowLeft, $rowTop)
                        [Console]::Write($rowBuilder.ToString())
                        [void]$rowBuilder.Clear()
                    }
                    if ($null -eq $lastFg -or [string]$fg -ne [string]$lastFg) {
                        [Console]::ForegroundColor = $fg
                        $lastFg = $fg
                    }
                    if ($null -ne $bg -and ($null -eq $lastBg -or [string]$bg -ne [string]$lastBg)) {
                        [Console]::BackgroundColor = $bg
                        $lastBg = $bg
                    }
                    $rowLeft = [int]$item.Left
                    $rowTop = [int]$item.Top
                }
                [void]$rowBuilder.Append([string]$item.Text)
            }
            if ($rowTop -ge 0 -and $rowBuilder.Length -gt 0) {
                [Console]::SetCursorPosition($rowLeft, $rowTop)
                [Console]::Write($rowBuilder.ToString())
            }
        }
    }
    catch {
        Write-Debug ("Frame flush skipped: {0}" -f $_.Exception.Message)
    }
}

function Read-PstTuiKey {
    [CmdletBinding()]
    [OutputType([System.ConsoleKeyInfo])]
    param ()

    if ($null -ne $script:PstTuiActiveFrame) {
        [void](Complete-PstTuiFrame)
    }

    if ($script:PstTuiSessionState -and $script:PstTuiSessionState.CancelRequested) {
        return New-Object System.ConsoleKeyInfo ([char]27, [ConsoleKey]::Escape, $false, $false, $false)
    }

    try {
        if ([Console]::KeyAvailable) {
            return [Console]::ReadKey($true)
        }
        return [Console]::ReadKey($true)
    }
    catch {
        return New-Object System.ConsoleKeyInfo ([char]27, [ConsoleKey]::Escape, $false, $false, $false)
    }
}

function Read-PstTuiQueuedKey {
    [CmdletBinding()]
    [OutputType([System.ConsoleKeyInfo[]])]
    param ()

    $keys = New-Object 'System.Collections.Generic.List[System.ConsoleKeyInfo]'
    try {
        while ([Console]::KeyAvailable) {
            [void]$keys.Add([Console]::ReadKey($true))
        }
    }
    catch {
        Write-Debug 'Queued key drain skipped.'
    }
    return [System.ConsoleKeyInfo[]]$keys.ToArray()
}

function Read-PstTuiIdleKey {
    <#
    .SYNOPSIS
        Reads a key immediately when one is queued. Sleeps only when the screen is idle.
    #>
    [CmdletBinding()]
    [OutputType([System.ConsoleKeyInfo])]
    param (
        [Parameter(Mandatory = $false)]
        [int]$IdleMilliseconds = 40
    )

    if ($null -ne $script:PstTuiActiveFrame) {
        [void](Complete-PstTuiFrame)
    }

    if ($script:PstTuiSessionState -and $script:PstTuiSessionState.CancelRequested) {
        return New-Object System.ConsoleKeyInfo ([char]27, [ConsoleKey]::Escape, $false, $false, $false)
    }

    try {
        if ([Console]::KeyAvailable) {
            return [Console]::ReadKey($true)
        }
    }
    catch {
        return New-Object System.ConsoleKeyInfo ([char]27, [ConsoleKey]::Escape, $false, $false, $false)
    }

    if ($IdleMilliseconds -gt 0) {
        Start-Sleep -Milliseconds $IdleMilliseconds
    }

    try {
        if ([Console]::KeyAvailable) {
            return [Console]::ReadKey($true)
        }
    }
    catch {
        return New-Object System.ConsoleKeyInfo ([char]27, [ConsoleKey]::Escape, $false, $false, $false)
    }

    return $null
}

function Enter-PstTuiSession {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingWriteHost', '', Justification = 'TUI session setup writes VT sequences directly to the console.')]
    [CmdletBinding()]
    [OutputType([hashtable])]
    param (
        [Parameter(Mandatory = $true)]
        [hashtable]$Theme
    )

    $saved = Save-PstTuiConsoleState
    $preserve = $false
    if ($Theme.ContainsKey('PreserveBackground')) {
        $preserve = [bool]$Theme.PreserveBackground
    }
    $script:PstTuiSessionState = @{
        CancelRequested     = $false
        PreserveBackground  = $preserve
    }
    Reset-PstTuiFrameHistory

    try { [Console]::TreatControlCAsInput = $true } catch { Write-Debug 'TreatControlCAsInput enable skipped.' }
    try { [Console]::CursorVisible = $false } catch { Write-Debug 'Cursor hide skipped.' }
    [void](Enable-PstTuiUtf8Output)

    $useVt = $false
    if ($Theme.ContainsKey('UseVirtualTerminal')) {
        $useVt = [bool]$Theme.UseVirtualTerminal
    }

    if ($useVt) {
        $saved.UsedVirtualTerminal = $true
        $saved.UsedAlternateBuffer = $true
        if (Test-PstTuiPowerShell7) {
            $saved.UsedSynchronizedOutput = $true
        }
        try {
            $esc = [char]27
            [Console]::Write(('{0}[?1049h{0}[?25l' -f $esc))
        }
        catch {
            Write-Debug 'Alternate buffer enable skipped.'
            $saved.UsedAlternateBuffer = $false
        }
    }
    else {
        try {
            if (-not $preserve) {
                [Console]::BackgroundColor = $Theme.Background
                $saved.PaintedSolidBackground = $true
            }
            [Console]::ForegroundColor = $Theme.TextForeground
        }
        catch {
            Write-Debug 'Console colour init skipped.'
        }
    }

    return $saved
}

function Exit-PstTuiSession {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $false)]
        [hashtable]$SavedState
    )

    Restore-PstTuiConsoleState -SavedState $SavedState
    Reset-PstTuiFrameHistory
    $script:PstTuiSessionState = $null
}

function Write-PstTuiBox {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true)]
        [int]$Left,

        [Parameter(Mandatory = $true)]
        [int]$Top,

        [Parameter(Mandatory = $true)]
        [int]$Width,

        [Parameter(Mandatory = $true)]
        [int]$Height,

        [Parameter(Mandatory = $false)]
        [string]$Title = '',

        [Parameter(Mandatory = $true)]
        [hashtable]$Theme
    )

    $lines = @(Format-PstTuiBox -Width $Width -Height $Height -Title $Title -Box $Theme.Box)
    for ($i = 0; $i -lt $lines.Count; $i++) {
        Write-PstTuiAt -Left $Left -Top ($Top + $i) -Text $lines[$i] -AnsiPrefix $Theme.TitleAnsi -ForegroundColor $Theme.TitleForeground -BackgroundColor $Theme.Background -UseVirtualTerminal $Theme.UseVirtualTerminal
    }
}
