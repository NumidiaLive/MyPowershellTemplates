# Inline widget cores used by the public helpers and the inline showcase.

function Wait-PstInlineContinue {
    [CmdletBinding()]
    param ()

    if (-not (Test-PstInlineInteractiveHost)) {
        return
    }
    $null = Read-PstInlineKey
}

function Show-PstInlineStaticBlock {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true)]
        [AllowEmptyString()]
        [string[]]$Line,

        [Parameter(Mandatory = $false)]
        [string]$Summary = ''
    )

    if (-not (Test-PstInlineInteractiveHost)) {
        foreach ($entry in @($Line)) {
            Write-PstInlineText -Text $entry -NewLine
        }
        return
    }

    Write-PstInlineBlock -Line $Line
    Wait-PstInlineContinue
    Complete-PstInlineBlock -Summary $Summary
}

function Invoke-PstInlineAnimation {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true)]
        [scriptblock]$Frame,

        [Parameter(Mandatory = $false)]
        [int]$Ticks = 16,

        [Parameter(Mandatory = $false)]
        [int]$IntervalMilliseconds = 80,

        [Parameter(Mandatory = $false)]
        [string]$Summary = ''
    )

    if (-not (Test-PstInlineInteractiveHost)) {
        $lines = @(& $Frame ($Ticks - 1))
        foreach ($entry in $lines) {
            Write-PstInlineText -Text $entry -NewLine
        }
        if (-not [string]::IsNullOrWhiteSpace($Summary)) {
            Write-PstInlineText -Text $Summary -NewLine
        }
        return
    }

    for ($tick = 0; $tick -lt $Ticks; $tick++) {
        $lines = @(& $Frame $tick)
        Write-PstInlineBlock -Line $lines
        Start-Sleep -Milliseconds $IntervalMilliseconds
    }
    Complete-PstInlineBlock -Summary $Summary
}

function Read-PstInlineRadioCore {
    [CmdletBinding()]
    [OutputType([int])]
    param (
        [Parameter(Mandatory = $true)]
        [string[]]$Item,

        [Parameter(Mandatory = $false)]
        [string]$Title = 'Choose one',

        [Parameter(Mandatory = $false)]
        [int]$StartIndex = 0
    )

    if (-not (Test-PstInlineInteractiveHost)) {
        if (@($Item).Count -le 0) { return -1 }
        return (Resolve-PstTuiRadioIndex -Index $StartIndex -Count @($Item).Count)
    }

    $index = Resolve-PstTuiRadioIndex -Index $StartIndex -Count @($Item).Count
    $width = Get-PstInlineWindowWidth
    $savedCursor = $true
    try { $savedCursor = [Console]::CursorVisible } catch { $savedCursor = $true }
    try { [Console]::CursorVisible = $false } catch { Write-Debug 'Inline cursor hide skipped.' }

    try {
        while ($true) {
            $lines = @(Format-PstInlineRadio -Item $Item -SelectedIndex $index -Title $Title -Width $width)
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

function Read-PstInlineInputCore {
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $true)]
        [string]$Prompt,

        [Parameter(Mandatory = $false)]
        [string]$Default = '',

        [Parameter(Mandatory = $false)]
        [scriptblock]$Validate
    )

    if (-not (Test-PstInlineInteractiveHost)) {
        return $Default
    }

    $value = $Default
    $errorText = ''
    $width = Get-PstInlineWindowWidth
    $savedCursor = $true
    try { $savedCursor = [Console]::CursorVisible } catch { $savedCursor = $true }
    try { [Console]::CursorVisible = $false } catch { Write-Debug 'Inline cursor hide skipped.' }

    try {
        while ($true) {
            $lines = @(Format-PstInlineInput -Prompt $Prompt -Value $value -ErrorText $errorText -Width $width)
            Write-PstInlineBlock -Line $lines
            $key = Read-PstInlineKey
            if ($key.Key -eq [ConsoleKey]::Escape) {
                Complete-PstInlineBlock -Summary ($Prompt + ' cancelled')
                return $null
            }
            if ($key.Key -eq [ConsoleKey]::Enter) {
                $ok = $true
                if ($Validate) {
                    $ok = [bool](& $Validate $value)
                }
                elseif ([string]::IsNullOrWhiteSpace($value)) {
                    $ok = $false
                }
                if ($ok) {
                    Complete-PstInlineBlock -Summary ($Prompt + ' ' + $value)
                    return $value
                }
                $errorText = 'Value is not valid'
                continue
            }
            if ($key.Key -eq [ConsoleKey]::Backspace) {
                if ($value.Length -gt 0) {
                    $value = $value.Substring(0, $value.Length - 1)
                }
                $errorText = ''
                continue
            }
            if (-not [char]::IsControl($key.KeyChar)) {
                $value += [string]$key.KeyChar
                $errorText = ''
            }
        }
    }
    finally {
        try { [Console]::CursorVisible = $savedCursor } catch { Write-Debug 'Inline cursor restore skipped.' }
        $script:PstInlineRegion = $null
    }
}

function Show-PstInlineMessageCore {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true)]
        [string]$Message,

        [Parameter(Mandatory = $false)]
        [ValidateSet('Info', 'Warn', 'Error')]
        [string]$Kind = 'Info',

        [Parameter(Mandatory = $false)]
        [switch]$Ascii
    )

    $width = 48
    try {
        $window = Get-PstInlineWindowWidth
        if ($window -lt $width) { $width = $window }
    }
    catch {
        $width = 48
    }
    $lines = @(Format-PstInlineMessage -Message $Message -Kind $Kind -Width $width -Ascii:$Ascii)
    Show-PstInlineStaticBlock -Line $lines -Summary ($Kind + ': ' + $Message)
}

function ConvertTo-PstInlineTableRow {
    [CmdletBinding()]
    [OutputType([object[]])]
    param (
        [Parameter(Mandatory = $false)]
        [AllowEmptyCollection()]
        [object[]]$InputObject,

        [Parameter(Mandatory = $false)]
        [string[]]$Property
    )

    $rows = @($InputObject)
    $names = @()
    if ($Property -and @($Property).Count -gt 0) {
        $names = @($Property)
    }
    elseif ($rows.Count -gt 0 -and $rows[0] -is [System.Collections.IDictionary]) {
        $names = @($rows[0].Keys)
    }
    elseif ($rows.Count -gt 0) {
        $names = @($rows[0].PSObject.Properties.Name)
    }

    $tableRows = @()
    foreach ($row in $rows) {
        $cells = @()
        foreach ($name in $names) {
            $value = ''
            if ($row -is [System.Collections.IDictionary] -and $row.Contains($name)) {
                $value = [string]$row[$name]
            }
            elseif ($null -ne $row -and $row.PSObject.Properties.Name -contains $name) {
                $value = [string]$row.$name
            }
            $cells += $value
        }
        $tableRows += , $cells
    }

    return [PSCustomObject]@{
        Header = [string[]]$names
        Row    = $tableRows
    }
}

function Show-PstInlineTableCore {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $false)]
        [AllowEmptyCollection()]
        [object[]]$InputObject,

        [Parameter(Mandatory = $false)]
        [string[]]$Property,

        [Parameter(Mandatory = $false)]
        [string]$Title = 'Table',

        [Parameter(Mandatory = $false)]
        [switch]$Ascii
    )

    $converted = ConvertTo-PstInlineTableRow -InputObject $InputObject -Property $Property
    $box = Get-PstTuiBoxDrawingSet -ForceAscii:$Ascii
    $lines = @($Title) + @(Format-PstTuiTable -Header $converted.Header -Row $converted.Row -Box $box)
    Show-PstInlineStaticBlock -Line $lines -Summary ($Title + ': ' + @($InputObject).Count + ' rows')
}
