# Interactive TUI widgets. Rendering strings come from PstTui.Pure.ps1.

function Show-PstTuiFrameChrome {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true)]
        [hashtable]$Theme,

        [Parameter(Mandatory = $true)]
        [string]$Title,

        [Parameter(Mandatory = $false)]
        [string]$Breadcrumb = '',

        [Parameter(Mandatory = $false)]
        [string]$StatusHint = 'Arrows Move  Enter Select  Esc Back',

        [Parameter(Mandatory = $false)]
        [string]$StatusMessage = ''
    )

    $size = Get-PstTuiWindowSize
    Start-PstTuiFrame -Theme $Theme
    Write-PstTuiBox -Left 0 -Top 0 -Width ($size.Width - 1) -Height ($size.Height - 2) -Title $Title -Theme $Theme
    if (-not [string]::IsNullOrWhiteSpace($Breadcrumb)) {
        Write-PstTuiAt -Left 2 -Top 1 -Text (Format-PstTuiPad -Text (' ' + $Breadcrumb) -Width ($size.Width - 5)) -AnsiPrefix $Theme.AccentAnsi -ForegroundColor $Theme.AccentForeground -BackgroundColor $Theme.Background -UseVirtualTerminal $Theme.UseVirtualTerminal
    }
    $status = Format-PstTuiStatusBar -Hint $StatusHint -Message $StatusMessage -Width ($size.Width - 1)
    Write-PstTuiAt -Left 0 -Top ($size.Height - 1) -Text $status -AnsiPrefix ($Theme.StatusFgAnsi + $Theme.StatusBgAnsi) -ForegroundColor $Theme.StatusForeground -BackgroundColor $Theme.StatusBackground -UseVirtualTerminal $Theme.UseVirtualTerminal -KeepBackground
}

function Write-PstTuiMenuLine {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true)]
        [AllowEmptyString()]
        [string[]]$Line,

        [Parameter(Mandatory = $true)]
        [int]$SelectedIndex,

        [Parameter(Mandatory = $true)]
        [int]$Top,

        [Parameter(Mandatory = $true)]
        [hashtable]$Theme
    )

    for ($i = 0; $i -lt @($Line).Count; $i++) {
        $selected = ($i -eq $SelectedIndex)
        $ansi = $Theme.TextAnsi
        $fg = $Theme.TextForeground
        $bg = $Theme.Background
        if ($selected) {
            $ansi = $Theme.SelectFgAnsi + $Theme.SelectBgAnsi
            $fg = $Theme.SelectForeground
            $bg = $Theme.SelectBackground
            Write-PstTuiAt -Left 2 -Top ($Top + $i) -Text $Line[$i] -AnsiPrefix $ansi -ForegroundColor $fg -BackgroundColor $bg -UseVirtualTerminal $Theme.UseVirtualTerminal -KeepBackground
        }
        else {
            Write-PstTuiAt -Left 2 -Top ($Top + $i) -Text $Line[$i] -AnsiPrefix $ansi -ForegroundColor $fg -BackgroundColor $bg -UseVirtualTerminal $Theme.UseVirtualTerminal
        }
    }
}

function Show-PstTuiMenu {
    [CmdletBinding()]
    [OutputType([int])]
    param (
        [Parameter(Mandatory = $true)]
        [string[]]$Item,

        [Parameter(Mandatory = $true)]
        [hashtable]$Theme,

        [Parameter(Mandatory = $false)]
        [string]$Title = 'Menu',

        [Parameter(Mandatory = $false)]
        [int]$StartIndex = 0
    )

    $index = Resolve-PstTuiRadioIndex -Index $StartIndex -Count @($Item).Count
    $size = Get-PstTuiWindowSize
    $width = $size.Width - 5
    $painted = $false
    $previousIndex = $index

    while ($true) {
        $lines = @(Format-PstTuiMenu -Item $Item -SelectedIndex $index -Width $width)
        $moved = $false
        if ($painted -and $previousIndex -ne $index) {
            $moved = Update-PstTuiMenuSelectionRow -Line $lines -PreviousIndex $previousIndex -SelectedIndex $index -Top 3 -Theme $Theme
        }
        if (-not $moved) {
            Show-PstTuiFrameChrome -Theme $Theme -Title $Title -Breadcrumb $Title -StatusHint 'Up/Down Move  Enter Select  Esc Cancel'
            Write-PstTuiMenuLine -Line $lines -SelectedIndex $index -Top 3 -Theme $Theme
            [void](Complete-PstTuiFrame)
        }
        $painted = $true
        $previousIndex = $index

        $pending = $true
        while ($pending) {
            $key = Read-PstTuiKey
            if ($key.Key -eq [ConsoleKey]::Escape) {
                return -1
            }
            if ($key.Key -eq [ConsoleKey]::UpArrow) {
                $index = Move-PstTuiMenuIndex -Index $index -Count @($Item).Count -Delta -1
            }
            elseif ($key.Key -eq [ConsoleKey]::DownArrow -or $key.Key -eq [ConsoleKey]::Tab) {
                $index = Move-PstTuiMenuIndex -Index $index -Count @($Item).Count -Delta 1
            }
            elseif ($key.Key -eq [ConsoleKey]::Enter) {
                return $index
            }

            $pending = $false
            try {
                if ([Console]::KeyAvailable -and ($key.Key -eq [ConsoleKey]::UpArrow -or $key.Key -eq [ConsoleKey]::DownArrow -or $key.Key -eq [ConsoleKey]::Tab)) {
                    $pending = $true
                }
            }
            catch {
                $pending = $false
            }
        }
    }
}

function Show-PstTuiCheckboxList {
    [CmdletBinding()]
    [OutputType([bool[]])]
    param (
        [Parameter(Mandatory = $true)]
        [string[]]$Item,

        [Parameter(Mandatory = $true)]
        [hashtable]$Theme,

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
    $index = 0
    $size = Get-PstTuiWindowSize
    $width = $size.Width - 5
    $painted = $false
    $previousIndex = $index
    $dirtyToggle = $false

    while ($true) {
        $lines = @(Format-PstTuiCheckboxList -Item $Item -Checked $state -SelectedIndex $index -Width $width)
        $moved = $false
        if ($painted -and -not $dirtyToggle -and $previousIndex -ne $index) {
            $moved = Update-PstTuiMenuSelectionRow -Line $lines -PreviousIndex $previousIndex -SelectedIndex $index -Top 3 -Theme $Theme
        }
        if (-not $moved) {
            Show-PstTuiFrameChrome -Theme $Theme -Title $Title -Breadcrumb $Title -StatusHint 'Up/Down Move  Space Tick  Enter Accept  Esc Cancel'
            Write-PstTuiMenuLine -Line $lines -SelectedIndex $index -Top 3 -Theme $Theme
            [void](Complete-PstTuiFrame)
        }
        $painted = $true
        $previousIndex = $index
        $dirtyToggle = $false

        $pending = $true
        while ($pending) {
            $key = Read-PstTuiKey
            if ($key.Key -eq [ConsoleKey]::Escape) {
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
                $dirtyToggle = $true
            }
            elseif ($key.Key -eq [ConsoleKey]::Enter) {
                return [bool[]]$state
            }

            $pending = $false
            try {
                if ([Console]::KeyAvailable -and ($key.Key -eq [ConsoleKey]::UpArrow -or $key.Key -eq [ConsoleKey]::DownArrow -or $key.Key -eq [ConsoleKey]::Tab)) {
                    $pending = $true
                }
            }
            catch {
                $pending = $false
            }
        }
    }
}

function Show-PstTuiRadioList {
    [CmdletBinding()]
    [OutputType([int])]
    param (
        [Parameter(Mandatory = $true)]
        [string[]]$Item,

        [Parameter(Mandatory = $true)]
        [hashtable]$Theme,

        [Parameter(Mandatory = $false)]
        [int]$StartIndex = 0,

        [Parameter(Mandatory = $false)]
        [string]$Title = 'Choose one'
    )

    $index = Resolve-PstTuiRadioIndex -Index $StartIndex -Count @($Item).Count
    $size = Get-PstTuiWindowSize
    $width = $size.Width - 5
    $painted = $false
    $previousIndex = $index

    while ($true) {
        $lines = @(Format-PstTuiRadioList -Item $Item -SelectedIndex $index -Width $width)
        $moved = $false
        if ($painted -and $previousIndex -ne $index) {
            $moved = Update-PstTuiMenuSelectionRow -Line $lines -PreviousIndex $previousIndex -SelectedIndex $index -Top 3 -Theme $Theme
        }
        if (-not $moved) {
            Show-PstTuiFrameChrome -Theme $Theme -Title $Title -Breadcrumb $Title -StatusHint 'Up/Down Choose  Enter Accept  Esc Cancel'
            Write-PstTuiMenuLine -Line $lines -SelectedIndex $index -Top 3 -Theme $Theme
            [void](Complete-PstTuiFrame)
        }
        $painted = $true
        $previousIndex = $index

        $pending = $true
        while ($pending) {
            $key = Read-PstTuiKey
            if ($key.Key -eq [ConsoleKey]::Escape) {
                return -1
            }
            if ($key.Key -eq [ConsoleKey]::UpArrow) {
                $index = Move-PstTuiMenuIndex -Index $index -Count @($Item).Count -Delta -1
            }
            elseif ($key.Key -eq [ConsoleKey]::DownArrow -or $key.Key -eq [ConsoleKey]::Tab) {
                $index = Move-PstTuiMenuIndex -Index $index -Count @($Item).Count -Delta 1
            }
            elseif ($key.Key -eq [ConsoleKey]::Enter -or $key.Key -eq [ConsoleKey]::Spacebar) {
                return $index
            }

            $pending = $false
            try {
                if ([Console]::KeyAvailable -and ($key.Key -eq [ConsoleKey]::UpArrow -or $key.Key -eq [ConsoleKey]::DownArrow -or $key.Key -eq [ConsoleKey]::Tab)) {
                    $pending = $true
                }
            }
            catch {
                $pending = $false
            }
        }
    }
}

function Show-PstTuiBusy {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true)]
        [string]$Message,

        [Parameter(Mandatory = $false)]
        [int]$Percent = -1,

        [Parameter(Mandatory = $true)]
        [int]$Tick,

        [Parameter(Mandatory = $true)]
        [hashtable]$Theme
    )

    $size = Get-PstTuiWindowSize
    $width = [Math]::Min(56, $size.Width - 4)
    $left = [int](($size.Width - $width) / 2)
    $top = [int](($size.Height - 5) / 2)
    Write-PstTuiBox -Left $left -Top $top -Width $width -Height 5 -Title 'Working' -Theme $Theme
    $ascii = $false
    if ($Theme.ContainsKey('UseAscii')) { $ascii = [bool]$Theme.UseAscii }
    $line = Format-PstTuiSpinnerLine -Index $Tick -Style $Theme.SpinnerStyle -Label $Message -Ascii:$ascii
    Write-PstTuiAt -Left ($left + 2) -Top ($top + 2) -Text (Format-PstTuiPad -Text (' ' + $line) -Width ($width - 4)) -AnsiPrefix $Theme.TextAnsi -ForegroundColor $Theme.TextForeground -BackgroundColor $Theme.Background -UseVirtualTerminal $Theme.UseVirtualTerminal
    if ($Percent -ge 0) {
        Write-Debug ("Busy overlay ignores determinate percent {0}; use the progress demo for bars." -f $Percent)
    }
}

function Read-PstTuiText {
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $true)]
        [string]$Prompt,

        [Parameter(Mandatory = $true)]
        [hashtable]$Theme,

        [Parameter(Mandatory = $false)]
        [AllowEmptyString()]
        [string]$Initial = '',

        [Parameter(Mandatory = $false)]
        [switch]$Mandatory,

        [Parameter(Mandatory = $false)]
        [string]$Pattern,

        [Parameter(Mandatory = $false)]
        [string[]]$ValidateSet
    )

    $buffer = $Initial
    $status = ''
    $size = Get-PstTuiWindowSize
    $width = $size.Width - 5
    $painted = $false
    $previousStatus = $status

    while ($true) {
        $field = Format-PstTuiInputField -Value $buffer -Width $width
        $updated = $false
        if ($painted -and $previousStatus -eq $status) {
            $updated = Update-PstTuiPreviousFrameRow -Top @(5) -Text @($field) -Theme $Theme -Left 2 -KeepBackground -ForegroundColor $Theme.SelectForeground -BackgroundColor $Theme.SelectBackground -AnsiPrefix ($Theme.SelectFgAnsi + $Theme.SelectBgAnsi)
        }
        if (-not $updated) {
            Show-PstTuiFrameChrome -Theme $Theme -Title 'Input' -Breadcrumb $Prompt -StatusHint 'Type value  Enter Accept  Esc Cancel' -StatusMessage $status
            Write-PstTuiAt -Left 2 -Top 3 -Text (Format-PstTuiPad -Text $Prompt -Width $width) -AnsiPrefix $Theme.AccentAnsi -ForegroundColor $Theme.AccentForeground -BackgroundColor $Theme.Background -UseVirtualTerminal $Theme.UseVirtualTerminal
            Write-PstTuiAt -Left 2 -Top 5 -Text $field -AnsiPrefix ($Theme.SelectFgAnsi + $Theme.SelectBgAnsi) -ForegroundColor $Theme.SelectForeground -BackgroundColor $Theme.SelectBackground -UseVirtualTerminal $Theme.UseVirtualTerminal -KeepBackground
            [void](Complete-PstTuiFrame)
        }
        $painted = $true
        $previousStatus = $status
        $key = Read-PstTuiKey
        if ($key.Key -eq [ConsoleKey]::Escape) {
            return $null
        }
        if ($key.Key -eq [ConsoleKey]::Enter) {
            $check = Test-PstTuiInputValue -Value $buffer -Mandatory:$Mandatory -Pattern $Pattern -ValidateSet $ValidateSet
            if ($check.IsValid) {
                return [string]$check.Value
            }
            $status = [string]$check.Message
            continue
        }
        if ($key.Key -eq [ConsoleKey]::Backspace) {
            if ($buffer.Length -gt 0) {
                $buffer = $buffer.Substring(0, $buffer.Length - 1)
            }
            continue
        }
        if (-not [char]::IsControl($key.KeyChar)) {
            $buffer += $key.KeyChar
        }
    }
}

function Show-PstTuiConfirm {
    [CmdletBinding()]
    [OutputType([bool])]
    param (
        [Parameter(Mandatory = $true)]
        [string]$Prompt,

        [Parameter(Mandatory = $true)]
        [hashtable]$Theme
    )

    $index = 1
    $choices = @('Yes', 'No')
    $size = Get-PstTuiWindowSize
    $width = $size.Width - 5
    $painted = $false
    $previousIndex = $index

    while ($true) {
        $lines = @(Format-PstTuiRadioList -Item $choices -SelectedIndex $index -Width 20)
        $moved = $false
        if ($painted -and $previousIndex -ne $index) {
            $moved = Update-PstTuiMenuSelectionRow -Line $lines -PreviousIndex $previousIndex -SelectedIndex $index -Top 5 -Theme $Theme
        }
        if (-not $moved) {
            Show-PstTuiFrameChrome -Theme $Theme -Title 'Confirm' -Breadcrumb $Prompt -StatusHint 'Left/Right Choose  Enter Accept  Esc Cancel'
            Write-PstTuiAt -Left 2 -Top 3 -Text (Format-PstTuiPad -Text $Prompt -Width $width) -AnsiPrefix $Theme.AccentAnsi -ForegroundColor $Theme.AccentForeground -BackgroundColor $Theme.Background -UseVirtualTerminal $Theme.UseVirtualTerminal
            Write-PstTuiMenuLine -Line $lines -SelectedIndex $index -Top 5 -Theme $Theme
            [void](Complete-PstTuiFrame)
        }
        $painted = $true
        $previousIndex = $index
        $key = Read-PstTuiKey
        if ($key.Key -eq [ConsoleKey]::Escape) {
            return $false
        }
        if ($key.Key -eq [ConsoleKey]::LeftArrow -or $key.Key -eq [ConsoleKey]::UpArrow) {
            $index = Move-PstTuiMenuIndex -Index $index -Count 2 -Delta -1
        }
        elseif ($key.Key -eq [ConsoleKey]::RightArrow -or $key.Key -eq [ConsoleKey]::DownArrow -or $key.Key -eq [ConsoleKey]::Tab) {
            $index = Move-PstTuiMenuIndex -Index $index -Count 2 -Delta 1
        }
        elseif ($key.Key -eq [ConsoleKey]::Enter -or $key.Key -eq [ConsoleKey]::Spacebar) {
            return ($index -eq 0)
        }
    }
}

function Show-PstTuiMessage {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true)]
        [string]$Message,

        [Parameter(Mandatory = $true)]
        [hashtable]$Theme,

        [Parameter(Mandatory = $false)]
        [string]$Title = 'Message'
    )

    $size = Get-PstTuiWindowSize
    $width = $size.Width - 5
    Show-PstTuiFrameChrome -Theme $Theme -Title $Title -Breadcrumb $Title -StatusHint 'Any key continues'
    $row = 3
    foreach ($line in @($Message -split '\r?\n')) {
        Write-PstTuiAt -Left 2 -Top $row -Text (Format-PstTuiPad -Text $line -Width $width) -AnsiPrefix $Theme.TextAnsi -ForegroundColor $Theme.TextForeground -BackgroundColor $Theme.Background -UseVirtualTerminal $Theme.UseVirtualTerminal
        $row++
    }
    [void](Complete-PstTuiFrame)
    [void](Read-PstTuiKey)
}
