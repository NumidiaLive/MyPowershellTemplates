# Plain CLI fallbacks for the public UI API. No ReadKey, no ANSI.

function Read-PstUiCliMenu {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingWriteHost', '', Justification = 'CLI menu writes numbered choices to the host.')]
    [CmdletBinding()]
    [OutputType([int])]
    param (
        [Parameter(Mandatory = $true)]
        [string[]]$Item,

        [Parameter(Mandatory = $false)]
        [string]$Title = 'Select an item',

        [Parameter(Mandatory = $false)]
        [int]$DefaultIndex = 0,

        [Parameter(Mandatory = $false)]
        [switch]$Interactive
    )

    $count = @($Item).Count
    if ($count -le 0) {
        return -1
    }
    $safeDefault = Resolve-PstTuiRadioIndex -Index $DefaultIndex -Count $count

    if (-not $Interactive) {
        return $safeDefault
    }

    Write-Host $Title
    for ($i = 0; $i -lt $count; $i++) {
        Write-Host ('  [{0}] {1}' -f ($i + 1), $Item[$i])
    }
    $raw = Read-Host ('Enter a number (default {0})' -f ($safeDefault + 1))
    if ([string]::IsNullOrWhiteSpace($raw)) {
        return $safeDefault
    }
    $parsed = 0
    if ([int]::TryParse($raw, [ref]$parsed) -and $parsed -ge 1 -and $parsed -le $count) {
        return ($parsed - 1)
    }
    return $safeDefault
}

function Read-PstUiCliCheckbox {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingWriteHost', '', Justification = 'CLI checkbox writes numbered choices to the host.')]
    [CmdletBinding()]
    [OutputType([bool[]])]
    param (
        [Parameter(Mandatory = $true)]
        [string[]]$Item,

        [Parameter(Mandatory = $false)]
        [bool[]]$Checked,

        [Parameter(Mandatory = $false)]
        [string]$Title = 'Select items',

        [Parameter(Mandatory = $false)]
        [switch]$Interactive
    )

    $state = @()
    for ($i = 0; $i -lt @($Item).Count; $i++) {
        $value = $false
        if ($Checked -and $i -lt @($Checked).Count) {
            $value = [bool]$Checked[$i]
        }
        $state += $value
    }

    if (-not $Interactive) {
        return [bool[]]$state
    }

    Write-Host $Title
    for ($i = 0; $i -lt @($Item).Count; $i++) {
        $mark = '[ ]'
        if ($state[$i]) { $mark = '[x]' }
        Write-Host ('  {0} {1} {2}' -f ($i + 1), $mark, $Item[$i])
    }
    $raw = Read-Host 'Enter numbers to toggle, separated by commas (Enter keeps defaults)'
    if ([string]::IsNullOrWhiteSpace($raw)) {
        return [bool[]]$state
    }
    foreach ($token in @($raw -split '[,;\s]+')) {
        $parsed = 0
        if ([int]::TryParse($token, [ref]$parsed) -and $parsed -ge 1 -and $parsed -le @($Item).Count) {
            $state = @(Switch-PstTuiCheckedItem -Checked $state -Index ($parsed - 1))
        }
    }
    return [bool[]]$state
}

function Read-PstUiCliRadio {
    [CmdletBinding()]
    [OutputType([int])]
    param (
        [Parameter(Mandatory = $true)]
        [string[]]$Item,

        [Parameter(Mandatory = $false)]
        [string]$Title = 'Choose one',

        [Parameter(Mandatory = $false)]
        [int]$DefaultIndex = 0,

        [Parameter(Mandatory = $false)]
        [switch]$Interactive
    )

    return (Read-PstUiCliMenu -Item $Item -Title $Title -DefaultIndex $DefaultIndex -Interactive:$Interactive)
}

function Read-PstUiCliInput {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingWriteHost', '', Justification = 'CLI input writes the prompt to the host.')]
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $true)]
        [string]$Prompt,

        [Parameter(Mandatory = $false)]
        [string]$Default = '',

        [Parameter(Mandatory = $false)]
        [scriptblock]$Validate,

        [Parameter(Mandatory = $false)]
        [switch]$Interactive
    )

    if (-not $Interactive) {
        return $Default
    }

    $raw = Read-Host $Prompt
    if ([string]::IsNullOrWhiteSpace($raw)) {
        $raw = $Default
    }
    if ($Validate -and -not [bool](& $Validate $raw)) {
        return $Default
    }
    return $raw
}

function Read-PstUiCliConfirm {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingWriteHost', '', Justification = 'CLI confirm writes the prompt to the host.')]
    [CmdletBinding()]
    [OutputType([bool])]
    param (
        [Parameter(Mandatory = $true)]
        [string]$Prompt,

        [Parameter(Mandatory = $false)]
        [switch]$DefaultYes,

        [Parameter(Mandatory = $false)]
        [switch]$Interactive
    )

    $fallback = $false
    if ($DefaultYes) { $fallback = $true }
    if (-not $Interactive) {
        return $fallback
    }

    $hint = 'y/N'
    if ($DefaultYes) { $hint = 'Y/n' }
    $raw = Read-Host ('{0} [{1}]' -f $Prompt, $hint)
    if ([string]::IsNullOrWhiteSpace($raw)) {
        return $fallback
    }
    if ($raw -match '^(y|yes)$') { return $true }
    if ($raw -match '^(n|no)$') { return $false }
    return $fallback
}

function Format-PstUiPlainTable {
    [CmdletBinding()]
    [OutputType([string[]])]
    param (
        [Parameter(Mandatory = $false)]
        [AllowEmptyCollection()]
        [object[]]$InputObject,

        [Parameter(Mandatory = $false)]
        [string[]]$Property
    )

    $rows = @($InputObject)
    if ($rows.Count -eq 0) {
        return [string[]]@()
    }

    $names = @()
    if ($Property -and @($Property).Count -gt 0) {
        $names = @($Property)
    }
    elseif ($rows[0] -is [System.Collections.IDictionary]) {
        $names = @($rows[0].Keys)
    }
    else {
        $names = @($rows[0].PSObject.Properties.Name)
    }

    $lines = New-Object 'System.Collections.Generic.List[string]'
    [void]$lines.Add(($names -join "`t"))
    foreach ($row in $rows) {
        $cells = @()
        foreach ($name in $names) {
            $value = ''
            if ($row -is [System.Collections.IDictionary] -and $row.Contains($name)) {
                $value = [string]$row[$name]
            }
            elseif ($row.PSObject.Properties.Name -contains $name) {
                $value = [string]$row.$name
            }
            $cells += $value
        }
        [void]$lines.Add(($cells -join "`t"))
    }
    return [string[]]$lines.ToArray()
}

function Invoke-PstUiFullscreenSession {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true)]
        [scriptblock]$Action
    )

    $useVt = Test-PstTuiVirtualTerminal
    $useTrueColor = $false
    if (Test-PstTuiPowerShell7) {
        $useTrueColor = Test-PstTuiTrueColor
    }
    $hostFg = [ConsoleColor]::Gray
    $hostBg = [ConsoleColor]::Black
    try { $hostFg = [Console]::ForegroundColor } catch { $hostFg = [ConsoleColor]::Gray }
    try { $hostBg = [Console]::BackgroundColor } catch { $hostBg = [ConsoleColor]::Black }
    $theme = Get-PstTuiTheme -Style Auto -UseVirtualTerminal $useVt -UseTrueColor $useTrueColor -HostForeground $hostFg -HostBackground $hostBg
    $saved = $null
    try {
        $saved = Enter-PstTuiSession -Theme $theme
        return (& $Action $theme)
    }
    finally {
        if ($saved) {
            Exit-PstTuiSession -SavedState $saved
        }
    }
}
