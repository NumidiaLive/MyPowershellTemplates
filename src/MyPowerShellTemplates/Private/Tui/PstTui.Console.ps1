# Console I/O for the TUI layer. Always restore state with Restore-PstTuiConsoleState.

$script:PstTuiSessionState = $null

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
        ForegroundColor      = [ConsoleColor]::Gray
        BackgroundColor      = [ConsoleColor]::Black
        CursorVisible        = $true
        TreatControlCAsInput = $false
        UsedAlternateBuffer  = $false
        UsedVirtualTerminal  = $false
    }

    try { $saved.ForegroundColor = [Console]::ForegroundColor } catch { $saved.ForegroundColor = [ConsoleColor]::Gray }
    try { $saved.BackgroundColor = [Console]::BackgroundColor } catch { $saved.BackgroundColor = [ConsoleColor]::Black }
    try { $saved.CursorVisible = [Console]::CursorVisible } catch { $saved.CursorVisible = $true }
    try { $saved.TreatControlCAsInput = [Console]::TreatControlCAsInput } catch { $saved.TreatControlCAsInput = $false }
    return $saved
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
            ForegroundColor      = [ConsoleColor]::Gray
            BackgroundColor      = [ConsoleColor]::Black
            CursorVisible        = $true
            TreatControlCAsInput = $false
            UsedAlternateBuffer  = $false
            UsedVirtualTerminal  = $false
        }
    }

    if ($SavedState.ContainsKey('UsedVirtualTerminal') -and $SavedState.UsedVirtualTerminal) {
        try {
            $esc = [char]27
            $reset = ''
            if (Test-PstTuiPowerShell7) {
                $psStyle = Get-Variable -Name PSStyle -ErrorAction SilentlyContinue
                if ($psStyle -and $psStyle.Value) {
                    $reset = [string]$psStyle.Value.Reset
                }
            }
            $showCursor = '{0}[?25h' -f $esc
            $leaveAlt = ''
            if ($SavedState.ContainsKey('UsedAlternateBuffer') -and $SavedState.UsedAlternateBuffer) {
                $leaveAlt = '{0}[?1049l' -f $esc
            }
            [Console]::Write(('{0}{1}{2}' -f $leaveAlt, $showCursor, $reset))
        }
        catch {
            Write-Debug 'VT restore skipped.'
        }
    }

    try { [Console]::TreatControlCAsInput = [bool]$SavedState.TreatControlCAsInput } catch { Write-Debug 'TreatControlCAsInput restore skipped.' }
    try { [Console]::ForegroundColor = $SavedState.ForegroundColor } catch { Write-Debug 'Foreground restore skipped.' }
    try { [Console]::BackgroundColor = $SavedState.BackgroundColor } catch { Write-Debug 'Background restore skipped.' }
    try { [Console]::ResetColor() } catch { Write-Debug 'ResetColor skipped.' }
    try { [Console]::CursorVisible = [bool]$SavedState.CursorVisible } catch { Write-Debug 'Cursor restore skipped.' }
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
        [bool]$UseVirtualTerminal = $false
    )

    if ($null -eq $Text) { $Text = '' }

    if ($null -ne $script:PstTuiActiveFrame) {
        $bg = $BackgroundColor
        if ($script:PstTuiActiveFrame.PreserveBackground) {
            $bg = $null
        }
        Set-PstTuiFrameText -Frame $script:PstTuiActiveFrame -Left $Left -Top $Top -Text $Text -ForegroundColor $ForegroundColor -BackgroundColor $bg -AnsiPrefix $AnsiPrefix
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
            [Console]::BackgroundColor = $BackgroundColor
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
    if ($useVt -and (Test-PstTuiPowerShell7)) {
        $syncStart = '{0}[?2026h' -f $esc
        $syncEnd = '{0}[?2026l' -f $esc
    }

    $builder = New-Object System.Text.StringBuilder
    [void]$builder.Append($syncStart)

    try {
        if ($useVt) {
            $reset = ''
            if (Test-PstTuiPowerShell7) {
                $psStyle = Get-Variable -Name PSStyle -ErrorAction SilentlyContinue
                if ($psStyle -and $psStyle.Value) {
                    $reset = [string]$psStyle.Value.Reset
                }
            }
            $defaultBg = ''
            if ($preserve) {
                $defaultBg = '{0}[49m' -f $esc
            }
            foreach ($item in @($Run)) {
                [void]$builder.Append(('{0}[{1};{2}H{3}{4}{5}{6}' -f $esc, ($item.Top + 1), ($item.Left + 1), $defaultBg, $item.Ansi, $item.Text, $reset))
            }
            [void]$builder.Append($syncEnd)
            [Console]::Write($builder.ToString())
        }
        else {
            foreach ($item in @($Run)) {
                [Console]::SetCursorPosition([int]$item.Left, [int]$item.Top)
                [Console]::ForegroundColor = $item.Fg
                if (-not $preserve -and $null -ne $item.Bg) {
                    [Console]::BackgroundColor = $item.Bg
                }
                [Console]::Write([string]$item.Text)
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

    while ($true) {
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
        Start-Sleep -Milliseconds 40
    }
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
    $script:PstTuiSessionState = @{ CancelRequested = $false }
    Reset-PstTuiFrameHistory

    try { [Console]::TreatControlCAsInput = $true } catch { Write-Debug 'TreatControlCAsInput enable skipped.' }
    try { [Console]::CursorVisible = $false } catch { Write-Debug 'Cursor hide skipped.' }

    $useVt = $false
    if ($Theme.ContainsKey('UseVirtualTerminal')) {
        $useVt = [bool]$Theme.UseVirtualTerminal
    }

    if ($useVt) {
        $saved.UsedVirtualTerminal = $true
        $saved.UsedAlternateBuffer = $true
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
            $preserve = $false
            if ($Theme.ContainsKey('PreserveBackground')) {
                $preserve = [bool]$Theme.PreserveBackground
            }
            if (-not $preserve) {
                [Console]::BackgroundColor = $Theme.Background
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
