# Inline / progressive TUI helpers. Draw only the lines a widget needs.
# Default terminal colours. No alternate buffer and no forced background.

$script:PstInlineWriteLog = $null
$script:PstInlineRegion = $null
$script:PstInlineProgressActive = $false
$script:PstInlineSpinnerActive = $false
$script:PstInlineVirtualTerminal = $null
$script:PstInlineVtReady = $false
$script:PstInlineColumnCount = $null
$script:PstInlineSimCursor = 0

function Test-PstInlineInteractiveHost {
    [CmdletBinding()]
    [OutputType([bool])]
    param ()

    if (-not (Test-PstUiInteractiveHost)) {
        return $false
    }
    try {
        $width = [Console]::WindowWidth
        if ($width -gt 0 -and $width -lt 20) {
            return $false
        }
    }
    catch {
        return $false
    }
    return $true
}

function Get-PstInlineWindowWidth {
    [CmdletBinding()]
    [OutputType([int])]
    param ()

    $width = 80
    try {
        if ([Console]::WindowWidth -gt 20) {
            $width = [Console]::WindowWidth
        }
    }
    catch {
        $width = 80
    }
    if ($width -gt 1) {
        return ($width - 1)
    }
    return $width
}

function Format-PstInlineMenu {
    [CmdletBinding()]
    [OutputType([string[]])]
    param (
        [Parameter(Mandatory = $true)]
        [AllowEmptyCollection()]
        [string[]]$Item,

        [Parameter(Mandatory = $true)]
        [int]$SelectedIndex,

        [Parameter(Mandatory = $false)]
        [string]$Title = '',

        [Parameter(Mandatory = $false)]
        [int]$Width = 60
    )

    $lines = New-Object 'System.Collections.Generic.List[string]'
    if (-not [string]::IsNullOrWhiteSpace($Title)) {
        [void]$lines.Add((Format-PstTuiPad -Text $Title -Width $Width))
    }
    $menu = @(Format-PstTuiMenu -Item $Item -SelectedIndex $SelectedIndex -Width $Width)
    foreach ($line in $menu) {
        [void]$lines.Add($line)
    }
    [void]$lines.Add((Format-PstTuiPad -Text 'Up/Down Move  Enter Select  Esc Cancel' -Width $Width))
    return [string[]]$lines.ToArray()
}

function Format-PstInlineCheckbox {
    [CmdletBinding()]
    [OutputType([string[]])]
    param (
        [Parameter(Mandatory = $true)]
        [AllowEmptyCollection()]
        [string[]]$Item,

        [Parameter(Mandatory = $true)]
        [AllowEmptyCollection()]
        [bool[]]$Checked,

        [Parameter(Mandatory = $true)]
        [int]$SelectedIndex,

        [Parameter(Mandatory = $false)]
        [string]$Title = '',

        [Parameter(Mandatory = $false)]
        [int]$Width = 60
    )

    $lines = New-Object 'System.Collections.Generic.List[string]'
    if (-not [string]::IsNullOrWhiteSpace($Title)) {
        [void]$lines.Add((Format-PstTuiPad -Text $Title -Width $Width))
    }
    $boxes = @(Format-PstTuiCheckboxList -Item $Item -Checked $Checked -SelectedIndex $SelectedIndex -Width $Width)
    foreach ($line in $boxes) {
        [void]$lines.Add($line)
    }
    [void]$lines.Add((Format-PstTuiPad -Text 'Up/Down Move  Space Tick  Enter Accept  Esc Cancel' -Width $Width))
    return [string[]]$lines.ToArray()
}

function Format-PstInlineConfirm {
    [CmdletBinding()]
    [OutputType([string[]])]
    param (
        [Parameter(Mandatory = $true)]
        [string]$Prompt,

        [Parameter(Mandatory = $true)]
        [int]$SelectedIndex,

        [Parameter(Mandatory = $false)]
        [int]$Width = 60
    )

    $yes = '  Yes'
    $no = '  No'
    if ($SelectedIndex -eq 0) { $yes = '> Yes' } else { $no = '> No' }
    return [string[]]@(
        (Format-PstTuiPad -Text $Prompt -Width $Width),
        (Format-PstTuiPad -Text ($yes + '    ' + $no) -Width $Width),
        (Format-PstTuiPad -Text 'Left/Right Choose  Enter Accept  Esc No' -Width $Width)
    )
}

function Format-PstInlineProgressLine {
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $true)]
        [int]$Percent,

        [Parameter(Mandatory = $false)]
        [string]$Label = '',

        [Parameter(Mandatory = $false)]
        [int]$Width = 24,

        [Parameter(Mandatory = $false)]
        [switch]$Ascii
    )

    $style = 'Classic'
    if (-not $Ascii -and (Test-PstTuiUnicodeAvailable)) {
        $style = 'Modern'
    }
    $bar = Format-PstTuiProgressBar -Percent $Percent -Width $Width -Style $style -Ascii:$Ascii
    if ([string]::IsNullOrWhiteSpace($Label)) {
        return $bar
    }
    return ('{0}  {1}' -f $Label, $bar)
}

function Format-PstInlineSpinnerLine {
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $true)]
        [int]$Index,

        [Parameter(Mandatory = $false)]
        [string]$Label = 'Working...',

        [Parameter(Mandatory = $false)]
        [switch]$Done,

        [Parameter(Mandatory = $false)]
        [switch]$Ascii
    )

    $style = 'Classic'
    if (-not $Ascii -and (Test-PstTuiUnicodeAvailable)) {
        $style = 'Circle'
    }
    return (Format-PstTuiSpinnerLine -Index $Index -Style $style -Label $Label -Done:$Done -Ascii:$Ascii)
}

function Get-PstInlineColumnCount {
    [CmdletBinding()]
    [OutputType([int])]
    param ()

    if ($null -ne $script:PstInlineColumnCount -and [int]$script:PstInlineColumnCount -gt 0) {
        return [int]$script:PstInlineColumnCount
    }

    $columns = 80
    try {
        if ([Console]::WindowWidth -gt 1) {
            $columns = [Console]::WindowWidth
        }
    }
    catch {
        $columns = 80
    }
    return $columns
}

function Get-PstInlinePhysicalHeight {
    [CmdletBinding()]
    [OutputType([int])]
    param (
        [Parameter(Mandatory = $true)]
        [AllowEmptyCollection()]
        [AllowEmptyString()]
        [string[]]$Line,

        [Parameter(Mandatory = $false)]
        [int]$Columns = 0
    )

    if ($Columns -le 0) {
        $Columns = Get-PstInlineColumnCount
    }
    if ($Columns -le 0) {
        $Columns = 80
    }

    $height = 0
    foreach ($entry in @($Line)) {
        $text = ''
        if ($null -ne $entry) {
            $text = [string]$entry
        }
        $chunk = $Columns - 1
        if ($chunk -lt 1) {
            $chunk = 1
        }
        if ($text.Length -le $chunk) {
            $height++
        }
        else {
            $height += [int][Math]::Ceiling($text.Length / [double]$chunk)
        }
    }
    return $height
}

function Split-PstInlinePhysicalLine {
    [CmdletBinding()]
    [OutputType([string[]])]
    param (
        [Parameter(Mandatory = $true)]
        [AllowEmptyString()]
        [string]$Text,

        [Parameter(Mandatory = $true)]
        [int]$Columns
    )

    if ($Columns -le 1) {
        $Columns = 2
    }
    $chunk = $Columns - 1
    if ([string]::IsNullOrEmpty($Text)) {
        return [string[]]@('')
    }
    if ($Text.Length -le $chunk) {
        return [string[]]@($Text)
    }

    $rows = New-Object 'System.Collections.Generic.List[string]'
    for ($offset = 0; $offset -lt $Text.Length; $offset += $chunk) {
        $length = [Math]::Min($chunk, $Text.Length - $offset)
        [void]$rows.Add($Text.Substring($offset, $length))
    }
    return [string[]]$rows.ToArray()
}

function Test-PstInlineVirtualTerminal {
    [CmdletBinding()]
    [OutputType([bool])]
    param ()

    if ($null -ne $script:PstInlineVirtualTerminal) {
        return [bool]$script:PstInlineVirtualTerminal
    }
    if (Test-PstTuiVirtualTerminal) {
        return $true
    }
    return [bool]$script:PstInlineVtReady
}

function Enable-PstInlineVirtualTerminal {
    [CmdletBinding()]
    param ()

    if ($script:PstInlineVtReady) {
        return
    }
    if (Test-PstTuiVirtualTerminal) {
        $script:PstInlineVtReady = $true
        return
    }
    if ($env:OS -ne 'Windows_NT') {
        $script:PstInlineVtReady = $true
        return
    }

    try {
        if (-not ('MyPowerShellTemplates.PstInlineNative' -as [type])) {
            Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
namespace MyPowerShellTemplates {
    public static class PstInlineNative {
        [DllImport("kernel32.dll", SetLastError = true)]
        public static extern IntPtr GetStdHandle(int nStdHandle);
        [DllImport("kernel32.dll", SetLastError = true)]
        public static extern bool GetConsoleMode(IntPtr hConsoleHandle, out int lpMode);
        [DllImport("kernel32.dll", SetLastError = true)]
        public static extern bool SetConsoleMode(IntPtr hConsoleHandle, int dwMode);
    }
}
'@
        }
        $handle = [MyPowerShellTemplates.PstInlineNative]::GetStdHandle(-11)
        $mode = 0
        if ([MyPowerShellTemplates.PstInlineNative]::GetConsoleMode($handle, [ref]$mode)) {
            $enabled = $mode -bor 0x0004
            if ([MyPowerShellTemplates.PstInlineNative]::SetConsoleMode($handle, $enabled)) {
                $script:PstInlineVtReady = $true
            }
        }
    }
    catch {
        Write-Debug 'Inline virtual terminal enable skipped.'
    }
}

function Write-PstInlineLog {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true)]
        [string]$Kind,

        [Parameter(Mandatory = $false)]
        [AllowEmptyString()]
        [string]$Text = '',

        [Parameter(Mandatory = $false)]
        [int]$Count = 0,

        [Parameter(Mandatory = $false)]
        [int]$Row = 0,

        [Parameter(Mandatory = $false)]
        [switch]$NewLine
    )

    if ($null -eq $script:PstInlineWriteLog) {
        return
    }
    [void]$script:PstInlineWriteLog.Add([PSCustomObject]@{
            Kind    = $Kind
            Text    = $Text
            Count   = $Count
            Row     = $Row
            NewLine = [bool]$NewLine
        })
}

function Get-PstInlineCursorTop {
    [CmdletBinding()]
    [OutputType([int])]
    param ()

    if ($null -ne $script:PstInlineWriteLog) {
        return [int]$script:PstInlineSimCursor
    }
    try {
        return [Console]::CursorTop
    }
    catch {
        return 0
    }
}

function Move-PstInlineCursorUp {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingWriteHost', '', Justification = 'Inline TUI moves the cursor with a VT sequence.')]
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true)]
        [int]$Count
    )

    if ($Count -le 0) {
        return
    }

    $target = (Get-PstInlineCursorTop) - $Count
    if ($target -lt 0) {
        $target = 0
    }

    if ($null -ne $script:PstInlineWriteLog) {
        if (Test-PstInlineVirtualTerminal) {
            Write-PstInlineLog -Kind 'CursorUp' -Count $Count -Text (([string][char]27) + ('[{0}A' -f $Count))
        }
        else {
            Write-PstInlineLog -Kind 'SetCursor' -Row $target -Count $Count
        }
        $script:PstInlineSimCursor = $target
        return
    }

    if (Test-PstInlineVirtualTerminal) {
        try {
            [Console]::Write(([string][char]27 + ('[{0}A' -f $Count) + [char]27 + '[0G'))
            return
        }
        catch {
            Write-Debug 'Inline VT cursor-up skipped.'
        }
    }

    try {
        [Console]::SetCursorPosition(0, $target)
    }
    catch {
        Write-Debug 'Inline cursor-up skipped.'
    }
}

function Write-PstInlinePhysicalRow {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingWriteHost', '', Justification = 'Inline TUI writes in-place console text.')]
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true)]
        [AllowEmptyString()]
        [string]$Text,

        [Parameter(Mandatory = $true)]
        [int]$Width
    )

    $padded = Format-PstTuiPad -Text $Text -Width $Width
    if ($null -ne $script:PstInlineWriteLog) {
        if (Test-PstInlineVirtualTerminal) {
            Write-PstInlineLog -Kind 'EraseLine' -Text ([string][char]27 + '[2K')
        }
        Write-PstInlineLog -Kind 'Text' -Text $padded -NewLine
        $script:PstInlineSimCursor = [int]$script:PstInlineSimCursor + 1
        return
    }

    if (Test-PstInlineVirtualTerminal) {
        try {
            [Console]::Write(([string][char]27 + '[2K'))
        }
        catch {
            Write-Debug 'Inline erase skipped.'
        }
    }
    Write-PstInlineText -Text $padded -NewLine
}

function Write-PstInlineText {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingWriteHost', '', Justification = 'Inline TUI writes in-place console text.')]
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true)]
        [AllowEmptyString()]
        [string]$Text,

        [Parameter(Mandatory = $false)]
        [switch]$NewLine
    )

    if ($null -ne $script:PstInlineWriteLog) {
        [void]$script:PstInlineWriteLog.Add([PSCustomObject]@{
                Text    = $Text
                NewLine = [bool]$NewLine
            })
        return
    }

    try {
        if ($NewLine) {
            [Console]::WriteLine($Text)
        }
        else {
            [Console]::Write($Text)
        }
    }
    catch {
        if ($NewLine) {
            Write-Host $Text
        }
        else {
            Write-Host $Text -NoNewline
        }
    }
}

function Get-PstInlineRenderRow {
    [CmdletBinding()]
    [OutputType([string[]])]
    param (
        [Parameter(Mandatory = $true)]
        [AllowEmptyCollection()]
        [AllowEmptyString()]
        [string[]]$Line
    )

    $columns = Get-PstInlineColumnCount
    $width = Get-PstInlineWindowWidth
    if ($width -ge $columns) {
        $width = [Math]::Max(1, $columns - 1)
    }

    $rows = New-Object 'System.Collections.Generic.List[string]'
    foreach ($entry in @($Line)) {
        $text = ''
        if ($null -ne $entry) {
            $text = [string]$entry
        }
        $physical = @(Split-PstInlinePhysicalLine -Text $text -Columns $columns)
        foreach ($piece in $physical) {
            [void]$rows.Add((Format-PstTuiPad -Text $piece -Width $width))
        }
    }
    return [string[]]$rows.ToArray()
}

function Write-PstInlineBlock {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true)]
        [AllowEmptyCollection()]
        [AllowEmptyString()]
        [string[]]$Line
    )

    Enable-PstInlineVirtualTerminal
    $width = Get-PstInlineWindowWidth
    $rows = @(Get-PstInlineRenderRow -Line $Line)
    $height = $rows.Count
    $previous = 0
    if ($null -ne $script:PstInlineRegion) {
        $previous = [int]$script:PstInlineRegion.Height
        if ($previous -le 0) {
            $previous = [int]$script:PstInlineRegion.Count
        }
        Move-PstInlineCursorUp -Count $previous
    }

    $start = Get-PstInlineCursorTop
    foreach ($row in $rows) {
        Write-PstInlinePhysicalRow -Text $row -Width $width
    }

    if ($previous -gt $height) {
        $extra = $previous - $height
        for ($i = 0; $i -lt $extra; $i++) {
            Write-PstInlinePhysicalRow -Text '' -Width $width
        }
        Move-PstInlineCursorUp -Count $extra
    }

    $script:PstInlineRegion = @{
        Top    = $start
        Count  = @($Line).Count
        Height = $height
    }
}

function Complete-PstInlineBlock {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $false)]
        [AllowEmptyString()]
        [string]$Summary = ''
    )

    if ($null -eq $script:PstInlineRegion) {
        if (-not [string]::IsNullOrWhiteSpace($Summary)) {
            Write-PstInlineText -Text $Summary -NewLine
        }
        return
    }

    Enable-PstInlineVirtualTerminal
    $width = Get-PstInlineWindowWidth
    $height = [int]$script:PstInlineRegion.Height
    if ($height -le 0) {
        $height = [int]$script:PstInlineRegion.Count
    }
    $keep = 0
    Move-PstInlineCursorUp -Count $height
    if (-not [string]::IsNullOrWhiteSpace($Summary)) {
        $keep = 1
        Write-PstInlinePhysicalRow -Text $Summary -Width $width
    }

    $clear = $height - $keep
    for ($i = 0; $i -lt $clear; $i++) {
        Write-PstInlinePhysicalRow -Text '' -Width $width
    }
    if ($clear -gt 0) {
        Move-PstInlineCursorUp -Count $clear
    }
    $script:PstInlineRegion = $null
}

function Write-PstInlineStatusLine {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true)]
        [AllowEmptyString()]
        [string]$Text,

        [Parameter(Mandatory = $false)]
        [switch]$Complete
    )

    $width = Get-PstInlineWindowWidth
    $padded = Format-PstTuiPad -Text $Text -Width $width
    if ($script:PstInlineProgressActive -or $script:PstInlineSpinnerActive) {
        Write-PstInlineText -Text ("`r" + $padded)
    }
    else {
        Write-PstInlineText -Text $padded
    }

    if ($Complete) {
        Write-PstInlineText -Text '' -NewLine
        $script:PstInlineProgressActive = $false
        $script:PstInlineSpinnerActive = $false
    }
}

function Read-PstInlineKey {
    [CmdletBinding()]
    [OutputType([System.ConsoleKeyInfo])]
    param ()

    try {
        return [Console]::ReadKey($true)
    }
    catch {
        return New-Object System.ConsoleKeyInfo ([char]27, [ConsoleKey]::Escape, $false, $false, $false)
    }
}

function Read-PstInlineMenuCore {
    [CmdletBinding()]
    [OutputType([int])]
    param (
        [Parameter(Mandatory = $true)]
        [string[]]$Item,

        [Parameter(Mandatory = $false)]
        [string]$Title = 'Select an item',

        [Parameter(Mandatory = $false)]
        [int]$StartIndex = 0
    )

    if (-not (Test-PstInlineInteractiveHost)) {
        Write-PstInlineText -Text ($Title + ' (non-interactive fallback: first item)') -NewLine
        foreach ($entry in @($Item)) {
            Write-PstInlineText -Text ('  ' + $entry) -NewLine
        }
        if (@($Item).Count -le 0) { return -1 }
        return 0
    }

    $index = Resolve-PstTuiRadioIndex -Index $StartIndex -Count @($Item).Count
    $width = Get-PstInlineWindowWidth
    $savedCursor = $true
    try { $savedCursor = [Console]::CursorVisible } catch { $savedCursor = $true }
    try { [Console]::CursorVisible = $false } catch { Write-Debug 'Inline cursor hide skipped.' }

    try {
        while ($true) {
            $lines = @(Format-PstInlineMenu -Item $Item -SelectedIndex $index -Title $Title -Width $width)
            Write-PstInlineBlock -Line $lines
            $key = Read-PstInlineKey
            if ($key.Key -eq [ConsoleKey]::Escape) {
                Complete-PstInlineBlock -Summary ($Title + ': cancelled')
                return -1
            }
            if ($key.Key -eq [ConsoleKey]::UpArrow) {
                $index = Move-PstTuiMenuIndex -Index $index -Count @($Item).Count -Delta -1
            }
            elseif ($key.Key -eq [ConsoleKey]::DownArrow -or $key.Key -eq [ConsoleKey]::Tab) {
                $index = Move-PstTuiMenuIndex -Index $index -Count @($Item).Count -Delta 1
            }
            elseif ($key.Key -eq [ConsoleKey]::Enter) {
                Complete-PstInlineBlock -Summary ($Title + ': ' + $Item[$index])
                return $index
            }
        }
    }
    finally {
        try { [Console]::CursorVisible = $savedCursor } catch { Write-Debug 'Inline cursor restore skipped.' }
        $script:PstInlineRegion = $null
    }
}

function Read-PstInlineCheckboxCore {
    [CmdletBinding()]
    [OutputType([bool[]])]
    param (
        [Parameter(Mandatory = $true)]
        [string[]]$Item,

        [Parameter(Mandatory = $false)]
        [bool[]]$Checked,

        [Parameter(Mandatory = $false)]
        [string]$Title = 'Select items'
    )

    $state = @()
    for ($i = 0; $i -lt @($Item).Count; $i++) {
        $value = $false
        if ($Checked -and $i -lt @($Checked).Count) {
            $value = [bool]$Checked[$i]
        }
        $state += $value
    }

    if (-not (Test-PstInlineInteractiveHost)) {
        Write-PstInlineText -Text ($Title + ' (non-interactive fallback: keep defaults)') -NewLine
        return [bool[]]$state
    }

    $index = 0
    $width = Get-PstInlineWindowWidth
    $savedCursor = $true
    try { $savedCursor = [Console]::CursorVisible } catch { $savedCursor = $true }
    try { [Console]::CursorVisible = $false } catch { Write-Debug 'Inline cursor hide skipped.' }

    try {
        while ($true) {
            $lines = @(Format-PstInlineCheckbox -Item $Item -Checked $state -SelectedIndex $index -Title $Title -Width $width)
            Write-PstInlineBlock -Line $lines
            $key = Read-PstInlineKey
            if ($key.Key -eq [ConsoleKey]::Escape) {
                Complete-PstInlineBlock -Summary ($Title + ': cancelled')
                return $null
            }
            if ($key.Key -eq [ConsoleKey]::UpArrow) {
                $index = Move-PstTuiMenuIndex -Index $index -Count @($Item).Count -Delta -1
            }
            elseif ($key.Key -eq [ConsoleKey]::DownArrow -or $key.Key -eq [ConsoleKey]::Tab) {
                $index = Move-PstTuiMenuIndex -Index $index -Count @($Item).Count -Delta 1
            }
            elseif ($key.Key -eq [ConsoleKey]::Spacebar) {
                $state = @(Switch-PstTuiCheckedItem -Checked $state -Index $index)
            }
            elseif ($key.Key -eq [ConsoleKey]::Enter) {
                $picked = @()
                for ($i = 0; $i -lt @($Item).Count; $i++) {
                    if ($state[$i]) { $picked += $Item[$i] }
                }
                $summary = $Title + ': (none)'
                if ($picked.Count -gt 0) {
                    $summary = $Title + ': ' + ($picked -join ', ')
                }
                Complete-PstInlineBlock -Summary $summary
                return [bool[]]$state
            }
        }
    }
    finally {
        try { [Console]::CursorVisible = $savedCursor } catch { Write-Debug 'Inline cursor restore skipped.' }
        $script:PstInlineRegion = $null
    }
}

function Read-PstInlineConfirmCore {
    [CmdletBinding()]
    [OutputType([bool])]
    param (
        [Parameter(Mandatory = $true)]
        [string]$Prompt,

        [Parameter(Mandatory = $false)]
        [switch]$DefaultYes
    )

    if (-not (Test-PstInlineInteractiveHost)) {
        $fallback = $false
        if ($DefaultYes) { $fallback = $true }
        Write-PstInlineText -Text ($Prompt + ' (non-interactive fallback: ' + $fallback + ')') -NewLine
        return $fallback
    }

    $index = 1
    if ($DefaultYes) { $index = 0 }
    $width = Get-PstInlineWindowWidth
    $savedCursor = $true
    try { $savedCursor = [Console]::CursorVisible } catch { $savedCursor = $true }
    try { [Console]::CursorVisible = $false } catch { Write-Debug 'Inline cursor hide skipped.' }

    try {
        while ($true) {
            $lines = @(Format-PstInlineConfirm -Prompt $Prompt -SelectedIndex $index -Width $width)
            Write-PstInlineBlock -Line $lines
            $key = Read-PstInlineKey
            if ($key.Key -eq [ConsoleKey]::Escape) {
                Complete-PstInlineBlock -Summary ($Prompt + ' No')
                return $false
            }
            if ($key.Key -eq [ConsoleKey]::LeftArrow -or $key.Key -eq [ConsoleKey]::UpArrow) {
                $index = Move-PstTuiMenuIndex -Index $index -Count 2 -Delta -1
            }
            elseif ($key.Key -eq [ConsoleKey]::RightArrow -or $key.Key -eq [ConsoleKey]::DownArrow -or $key.Key -eq [ConsoleKey]::Tab) {
                $index = Move-PstTuiMenuIndex -Index $index -Count 2 -Delta 1
            }
            elseif ($key.Key -eq [ConsoleKey]::Enter -or $key.Key -eq [ConsoleKey]::Spacebar) {
                $answer = 'No'
                if ($index -eq 0) { $answer = 'Yes' }
                Complete-PstInlineBlock -Summary ($Prompt + ' ' + $answer)
                return ($index -eq 0)
            }
            elseif ($key.KeyChar -eq 'y' -or $key.KeyChar -eq 'Y') {
                Complete-PstInlineBlock -Summary ($Prompt + ' Yes')
                return $true
            }
            elseif ($key.KeyChar -eq 'n' -or $key.KeyChar -eq 'N') {
                Complete-PstInlineBlock -Summary ($Prompt + ' No')
                return $false
            }
        }
    }
    finally {
        try { [Console]::CursorVisible = $savedCursor } catch { Write-Debug 'Inline cursor restore skipped.' }
        $script:PstInlineRegion = $null
    }
}

function Write-PstInlineSpinnerCore {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $false)]
        [string]$Label = 'Working...',

        [Parameter(Mandatory = $false)]
        [int]$DurationMilliseconds = 1200,

        [Parameter(Mandatory = $false)]
        [scriptblock]$ScriptBlock,

        [Parameter(Mandatory = $false)]
        [switch]$Ascii
    )

    if (-not (Test-PstInlineInteractiveHost)) {
        Write-PstInlineText -Text (Format-PstInlineSpinnerLine -Index 0 -Label $Label -Done -Ascii:$Ascii) -NewLine
        if ($ScriptBlock) {
            & $ScriptBlock
        }
        return
    }

    $tick = 0
    $script:PstInlineSpinnerActive = $true
    try {
        if ($ScriptBlock) {
            Write-PstInlineStatusLine -Text (Format-PstInlineSpinnerLine -Index $tick -Label $Label -Ascii:$Ascii)
            & $ScriptBlock
        }
        else {
            $started = Get-Date
            while (((Get-Date) - $started).TotalMilliseconds -lt $DurationMilliseconds) {
                Write-PstInlineStatusLine -Text (Format-PstInlineSpinnerLine -Index $tick -Label $Label -Ascii:$Ascii)
                $tick++
                Start-Sleep -Milliseconds 80
            }
        }
        Write-PstInlineStatusLine -Text (Format-PstInlineSpinnerLine -Index 0 -Label $Label -Done -Ascii:$Ascii) -Complete
    }
    finally {
        $script:PstInlineSpinnerActive = $false
    }
}

function Write-PstInlineProgressCore {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true)]
        [int]$Percent,

        [Parameter(Mandatory = $false)]
        [string]$Label = '',

        [Parameter(Mandatory = $false)]
        [switch]$Completed,

        [Parameter(Mandatory = $false)]
        [switch]$Ascii
    )

    $line = Format-PstInlineProgressLine -Percent $Percent -Label $Label -Ascii:$Ascii
    if (-not (Test-PstInlineInteractiveHost)) {
        if ($Completed -or $Percent -ge 100 -or -not $script:PstInlineProgressActive) {
            Write-PstInlineText -Text $line -NewLine
        }
        $script:PstInlineProgressActive = -not ($Completed -or $Percent -ge 100)
        return
    }

    $script:PstInlineProgressActive = $true
    $done = [bool]$Completed -or ($Percent -ge 100)
    Write-PstInlineStatusLine -Text $line -Complete:$done
}
