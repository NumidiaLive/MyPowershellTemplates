# Inline / progressive TUI helpers. Draw only the lines a widget needs.
# Default terminal colours. No alternate buffer and no forced background.

$script:PstInlineWriteLog = $null
$script:PstInlineRegion = $null
$script:PstInlineProgressActive = $false
$script:PstInlineSpinnerActive = $false

function Test-PstInlineInteractiveHost {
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

function Write-PstInlineBlock {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true)]
        [AllowEmptyCollection()]
        [string[]]$Line
    )

    $width = Get-PstInlineWindowWidth
    $count = @($Line).Count
    $top = 0
    $rewrite = $false
    if ($null -ne $script:PstInlineRegion) {
        $rewrite = $true
        $top = [int]$script:PstInlineRegion.Top
        $previous = [int]$script:PstInlineRegion.Count
        if ($previous -gt $count) {
            $count = $previous
        }
    }
    else {
        try { $top = [Console]::CursorTop } catch { $top = 0 }
    }

    for ($i = 0; $i -lt $count; $i++) {
        $text = ''
        if ($i -lt @($Line).Count) {
            $text = [string]$Line[$i]
        }
        $padded = Format-PstTuiPad -Text $text -Width $width
        if ($rewrite -or $i -gt 0 -or $null -ne $script:PstInlineRegion) {
            try {
                [Console]::SetCursorPosition(0, ($top + $i))
            }
            catch {
                Write-Debug 'Inline cursor move skipped.'
            }
        }
        Write-PstInlineText -Text $padded -NewLine
    }

    $script:PstInlineRegion = @{
        Top   = $top
        Count = @($Line).Count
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

    $width = Get-PstInlineWindowWidth
    $top = [int]$script:PstInlineRegion.Top
    $count = [int]$script:PstInlineRegion.Count
    $keep = 0
    if (-not [string]::IsNullOrWhiteSpace($Summary)) {
        $keep = 1
        try { [Console]::SetCursorPosition(0, $top) } catch { Write-Debug 'Inline summary cursor skipped.' }
        Write-PstInlineText -Text (Format-PstTuiPad -Text $Summary -Width $width) -NewLine
    }

    for ($i = $keep; $i -lt $count; $i++) {
        try { [Console]::SetCursorPosition(0, ($top + $i)) } catch { Write-Debug 'Inline clear cursor skipped.' }
        Write-PstInlineText -Text (Format-PstTuiPad -Text '' -Width $width) -NewLine
    }

    try {
        [Console]::SetCursorPosition(0, ($top + $keep))
    }
    catch {
        Write-Debug 'Inline cursor restore skipped.'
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
