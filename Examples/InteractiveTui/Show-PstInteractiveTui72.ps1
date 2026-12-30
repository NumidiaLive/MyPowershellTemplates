#Requires -Version 7.2
<#
.SYNOPSIS
    PowerShell 7.2+ interactive retro TUI for MyPowerShellTemplates.

.DESCRIPTION
    Keyboard-driven, pre-GUI style console browser for the module's current public
    template functions, with modern terminal niceties: $PSStyle / ANSI VT sequences,
    optional 24-bit colour, the alternate screen buffer, Unicode spinners, smooth
    block progress bars, a highlighted selection bar, and terminal resize handling.

    When $Host.UI.SupportsVirtualTerminal is false, or output is redirected, the
    example falls back to classic console colours or skips the interactive UI.

    Functions are discovered through Get-PstPublicFunction. Parameter prompts reuse
    Get-PstTuiParameterMap where available and are validated against Get-Command
    metadata. The command line is previewed, -WhatIf is offered when ShouldProcess
    is supported, and a real run happens only after confirmation.

    This script is an example. It is not exported by the module and is not packaged
    for the PowerShell Gallery.

    Dot-source the script to load helper functions without starting the interactive UI:
        . ./Examples/InteractiveTui/Show-PstInteractiveTui72.ps1

.PARAMETER ModulePath
    Optional path to MyPowerShellTemplates.psd1. Defaults to the repo module next to
    this example.

.PARAMETER SkipInteractive
    Parse and initialise only. Used by automated tests and non-interactive hosts.

.EXAMPLE
    Import-Module ./src/MyPowerShellTemplates/MyPowerShellTemplates.psd1 -Force
    ./Examples/InteractiveTui/Show-PstInteractiveTui72.ps1

    Starts the PowerShell 7.2+ TUI.

.EXAMPLE
    ./Examples/InteractiveTui/Show-PstInteractiveTui72.ps1 -SkipInteractive

    Loads the example without opening the interactive console UI.

.NOTES
    Version:        1.0
    Author:         numidia
    Creation Date:  2026-12-29
    Purpose/Change: Interactive retro TUI example for PowerShell 7.2+
#>
[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingWriteHost', '', Justification = 'Interactive TUI example writes directly to the console; $Host.UI.Write and [Console]::Write are used for rendering.')]
[CmdletBinding()]
param (
    [Parameter(Mandatory = $false)]
    [string]$ModulePath,

    [Parameter(Mandatory = $false)]
    [switch]$SkipInteractive
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

#region Pure helpers

function Get-PstTui72BoxDrawingSet {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param (
        [Parameter(Mandatory = $false)]
        [switch]$ForceAscii
    )

    $ascii = @{
        Horizontal  = '-'
        Vertical    = '|'
        TopLeft     = '+'
        TopRight    = '+'
        BottomLeft  = '+'
        BottomRight = '+'
        TeeLeft     = '+'
        TeeRight    = '+'
        Cross       = '+'
    }

    if ($ForceAscii) {
        return $ascii
    }

    $unicode = @{
        Horizontal  = '─'
        Vertical    = '│'
        TopLeft     = '┌'
        TopRight    = '┐'
        BottomLeft  = '└'
        BottomRight = '┘'
        TeeLeft     = '├'
        TeeRight    = '┤'
        Cross       = '┼'
    }

    try {
        $encoding = [Console]::OutputEncoding
        foreach ($glyph in @($unicode.Values)) {
            $roundTrip = $encoding.GetString($encoding.GetBytes($glyph))
            if ($roundTrip -ne $glyph) {
                return $ascii
            }
        }
        return $unicode
    }
    catch {
        return $ascii
    }
}

function Move-PstTui72MenuIndex {
    [CmdletBinding()]
    [OutputType([int])]
    param (
        [Parameter(Mandatory = $true)]
        [int]$Index,

        [Parameter(Mandatory = $true)]
        [int]$Count,

        [Parameter(Mandatory = $true)]
        [int]$Delta
    )

    if ($Count -le 0) {
        return 0
    }

    $next = ($Index + $Delta) % $Count
    if ($next -lt 0) {
        $next += $Count
    }
    return $next
}

function Resolve-PstTui72RadioIndex {
    [CmdletBinding()]
    [OutputType([int])]
    param (
        [Parameter(Mandatory = $true)]
        [int]$Index,

        [Parameter(Mandatory = $true)]
        [int]$Count
    )

    if ($Count -le 0) { return 0 }
    if ($Index -lt 0) { return 0 }
    if ($Index -ge $Count) { return $Count - 1 }
    return $Index
}

function Switch-PstTui72CheckedItem {
    [CmdletBinding()]
    [OutputType([bool[]])]
    param (
        [Parameter(Mandatory = $true)]
        [AllowEmptyCollection()]
        [bool[]]$Checked,

        [Parameter(Mandatory = $true)]
        [int]$Index
    )

    $copy = @($Checked)
    if ($Index -ge 0 -and $Index -lt $copy.Count) {
        $copy[$Index] = -not [bool]$copy[$Index]
    }
    return [bool[]]$copy
}

function Format-PstTui72ProgressBar {
    <#
    .SYNOPSIS
        Renders a smooth block progress bar using eighth-block glyphs.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $true)]
        [int]$Percent,

        [Parameter(Mandatory = $false)]
        [int]$Width = 24,

        [Parameter(Mandatory = $false)]
        [switch]$Ascii
    )

    if ($Percent -lt 0) { $Percent = 0 }
    if ($Percent -gt 100) { $Percent = 100 }
    if ($Width -lt 4) { $Width = 4 }

    $unicodeOk = $false
    try { $unicodeOk = ([Console]::OutputEncoding.CodePage -eq 65001) } catch { $unicodeOk = $false }
    if ($Ascii -or -not $unicodeOk) {
        $filled = [int][Math]::Floor(($Percent / 100.0) * $Width)
        if ($filled -gt $Width) { $filled = $Width }
        $bar = ('#' * $filled) + ('-' * ($Width - $filled))
        return ('[{0}] {1,3}%' -f $bar, $Percent)
    }

    $partials = @('▏', '▎', '▍', '▌', '▋', '▊', '▉', '█')
    $units = ($Percent / 100.0) * $Width * 8
    $full = [int][Math]::Floor($units / 8)
    $remainder = [int][Math]::Floor($units) % 8
    if ($full -gt $Width) { $full = $Width }

    $bar = '█' * $full
    if ($full -lt $Width -and $remainder -gt 0) {
        $bar += $partials[$remainder - 1]
        $full++
    }
    if ($full -lt $Width) {
        $bar += '░' * ($Width - $full)
    }
    return ('{0} {1,3}%' -f $bar, $Percent)
}

function Get-PstTui72SpinnerFrame {
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $true)]
        [int]$Index,

        [Parameter(Mandatory = $false)]
        [ValidateSet('Circle', 'Braille')]
        [string]$Style = 'Circle'
    )

    $unicodeOk = $false
    try { $unicodeOk = ([Console]::OutputEncoding.CodePage -eq 65001) } catch { $unicodeOk = $false }

    $frames = if ($Style -eq 'Braille') {
        if ($unicodeOk) {
            @('⠋', '⠙', '⠹', '⠸', '⠼', '⠴', '⠦', '⠧', '⠇', '⠏')
        }
        else {
            @('[=  ]', '[ = ]', '[  =]', '[ = ]')
        }
    }
    else {
        if ($unicodeOk) {
            @('◐', '◓', '◑', '◒')
        }
        else {
            @('.', 'o', 'O', 'o')
        }
    }

    $safe = $Index % $frames.Count
    if ($safe -lt 0) {
        $safe += $frames.Count
    }
    return $frames[$safe]
}

function Format-PstTui72Pad {
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $false)]
        [AllowNull()]
        [AllowEmptyString()]
        [string]$Text,

        [Parameter(Mandatory = $true)]
        [int]$Width
    )

    $Text ??= ''
    if ($Width -le 0) { return '' }
    if ($Text.Length -gt $Width) {
        if ($Width -le 1) { return $Text.Substring(0, $Width) }
        return $Text.Substring(0, $Width - 1) + '…'
    }
    return $Text.PadRight($Width)
}

function Get-PstTui72VerbName {
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $true)]
        [string]$Name
    )

    $dash = $Name.IndexOf('-')
    return $dash -gt 0 ? $Name.Substring(0, $dash) : $Name
}

function Get-PstTui72VerbGroup {
    [CmdletBinding()]
    [OutputType([object[]])]
    param (
        [Parameter(Mandatory = $true)]
        [AllowEmptyCollection()]
        [object[]]$Catalog
    )

    $buckets = @{}
    foreach ($item in @($Catalog)) {
        $verb = Get-PstTui72VerbName -Name ([string]$item.Name)
        if (-not $buckets.ContainsKey($verb)) {
            $buckets[$verb] = [System.Collections.Generic.List[object]]::new()
        }
        $buckets[$verb].Add($item)
    }

    $groups = foreach ($verb in @($buckets.Keys | Sort-Object)) {
        [PSCustomObject]@{
            Verb      = $verb
            Functions = @($buckets[$verb] | Sort-Object -Property Name)
        }
    }
    return @($groups)
}

function Test-PstTui72CommandParameter {
    [CmdletBinding()]
    [OutputType([bool])]
    param (
        [Parameter(Mandatory = $true)]
        [string]$FunctionName,

        [Parameter(Mandatory = $true)]
        [string]$ParameterName
    )

    $command = Get-Command -Name $FunctionName -ErrorAction Stop
    return [bool]$command.Parameters.ContainsKey($ParameterName)
}

function Get-PstTui72CommonParameterName {
    [CmdletBinding()]
    [OutputType([string[]])]
    param ()

    $names = @(
        [System.Management.Automation.PSCmdlet]::CommonParameters
        [System.Management.Automation.PSCmdlet]::OptionalCommonParameters
    )
    if ($names -notcontains 'ProgressAction') {
        $names += 'ProgressAction'
    }
    return [string[]]$names
}

function Format-PstTui72CommandLine {
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $true)]
        [string]$FunctionName,

        [Parameter(Mandatory = $false)]
        [hashtable]$BoundParameter
    )

    $BoundParameter ??= @{}
    $parts = [System.Collections.Generic.List[string]]::new()
    $parts.Add($FunctionName)

    foreach ($key in @($BoundParameter.Keys | Sort-Object)) {
        $value = $BoundParameter[$key]
        if ($value -is [switch] -or $value -is [bool]) {
            if ([bool]$value) { $parts.Add("-$key") }
            continue
        }
        if ($null -eq $value) { continue }
        $text = [string]$value
        if ([string]::IsNullOrWhiteSpace($text)) { continue }
        $escaped = $text.Replace("'", "''")
        $parts.Add($text -match '[\s''"]' ? "-$key '$escaped'" : "-$key $escaped")
    }

    return ($parts -join ' ')
}

function Get-PstTui72ValidateSetValue {
    [CmdletBinding()]
    [OutputType([string[]])]
    param (
        [Parameter(Mandatory = $true)]
        [System.Management.Automation.ParameterMetadata]$Parameter
    )

    foreach ($attribute in @($Parameter.Attributes)) {
        if ($attribute -is [System.Management.Automation.ValidateSetAttribute]) {
            return [string[]]@($attribute.ValidValues)
        }
    }
    return [string[]]@()
}

function Test-PstTui72ParameterMandatory {
    [CmdletBinding()]
    [OutputType([bool])]
    param (
        [Parameter(Mandatory = $true)]
        [System.Management.Automation.ParameterMetadata]$Parameter
    )

    foreach ($attribute in @($Parameter.Attributes)) {
        if ($attribute -is [System.Management.Automation.ParameterAttribute] -and $attribute.Mandatory) {
            return $true
        }
    }
    return $false
}

function ConvertTo-PstTui72CanonicalValidateSet {
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $false)]
        [AllowEmptyString()]
        [string]$Value,

        [Parameter(Mandatory = $true)]
        [string[]]$ValidateSet
    )

    if ([string]::IsNullOrWhiteSpace($Value)) { return '' }
    $trimmed = $Value.Trim()
    $exact = $ValidateSet | Where-Object { $_ -eq $trimmed } | Select-Object -First 1
    if ($exact) { return $exact }
    $insensitive = $ValidateSet | Where-Object { $_ -eq $trimmed } | Select-Object -First 1
    if (-not $insensitive) {
        $insensitive = $ValidateSet | Where-Object { [string]::Equals($_, $trimmed, [System.StringComparison]::OrdinalIgnoreCase) } | Select-Object -First 1
    }
    return $insensitive ?? $trimmed
}

#endregion Pure helpers

#region Module discovery

function Get-PstTui72DefaultModulePath {
    [CmdletBinding()]
    [OutputType([string])]
    param ()

    $examplesRoot = $PSScriptRoot
    if ([string]::IsNullOrWhiteSpace($examplesRoot) -and $PSCommandPath) {
        $examplesRoot = Split-Path -Path $PSCommandPath -Parent
    }
    $repoRoot = Split-Path -Path (Split-Path -Path $examplesRoot -Parent) -Parent
    return Join-Path $repoRoot 'src' 'MyPowerShellTemplates' 'MyPowerShellTemplates.psd1'
}

function Import-PstTui72Module {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $false)]
        [string]$Path
    )

    if (Get-Module -Name 'MyPowerShellTemplates') {
        return
    }

    $Path = $Path ?? (Get-PstTui72DefaultModulePath)
    if ([string]::IsNullOrWhiteSpace($Path)) {
        $Path = Get-PstTui72DefaultModulePath
    }
    if (-not (Test-Path -Path $Path)) {
        throw "MyPowerShellTemplates manifest not found: $Path"
    }
    Import-Module -Name $Path -Force -ErrorAction Stop | Out-Null
}

function Get-PstTui72Catalog {
    [CmdletBinding()]
    [OutputType([object[]])]
    param ()

    $module = Get-Module -Name 'MyPowerShellTemplates'
    if (-not $module) {
        throw 'Import MyPowerShellTemplates before starting the TUI example.'
    }
    return @(& $module { @(Get-PstPublicFunction) })
}

function Get-PstTui72ParameterMap {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param ()

    $module = Get-Module -Name 'MyPowerShellTemplates'
    if (-not $module) {
        throw 'Import MyPowerShellTemplates before starting the TUI example.'
    }
    return & $module { Get-PstTuiParameterMap }
}

function Get-PstTui72FunctionHelpText {
    [CmdletBinding()]
    [OutputType([string[]])]
    param (
        [Parameter(Mandatory = $true)]
        [string]$FunctionName
    )

    $help = Get-Help -Name $FunctionName -Full -ErrorAction SilentlyContinue
    if (-not $help) {
        return @('(no help available)')
    }

    $lines = [System.Collections.Generic.List[string]]::new()
    if ($help.Synopsis) {
        $lines.Add('Synopsis: ' + ([string]$help.Synopsis).Trim())
    }
    if ($help.Description) {
        $description = ($help.Description | Out-String).Trim()
        if (-not [string]::IsNullOrWhiteSpace($description)) {
            $lines.Add('')
            $lines.Add('Description:')
            foreach ($line in ($description -split '\r?\n')) {
                $lines.Add($line.TrimEnd())
            }
        }
    }
    return [string[]]$lines.ToArray()
}

function Get-PstTui72ParameterField {
    [CmdletBinding()]
    [OutputType([object[]])]
    param (
        [Parameter(Mandatory = $true)]
        [string]$FunctionName
    )

    $command = Get-Command -Name $FunctionName -ErrorAction Stop
    $common = Get-PstTui72CommonParameterName
    $map = Get-PstTui72ParameterMap
    $promptLookup = @{}
    if ($map.ContainsKey($FunctionName)) {
        foreach ($definition in @($map[$FunctionName])) {
            $promptLookup[$definition.Name] = $definition
        }
    }

    $fields = foreach ($parameter in @($command.Parameters.Values | Sort-Object -Property Name)) {
        if ($common -contains $parameter.Name) { continue }
        if (-not (Test-PstTui72CommandParameter -FunctionName $FunctionName -ParameterName $parameter.Name)) { continue }

        $validateSet = @(Get-PstTui72ValidateSetValue -Parameter $parameter)
        $kind = 'String'
        if ($parameter.ParameterType -eq [switch] -or $parameter.ParameterType -eq [bool]) {
            $kind = 'Switch'
        }
        elseif ($validateSet.Count -gt 0) {
            $kind = 'ValidateSet'
        }

        $prompt = $parameter.Name
        $passSwitch = $null
        $mandatory = Test-PstTui72ParameterMandatory -Parameter $parameter
        if ($promptLookup.ContainsKey($parameter.Name)) {
            $definition = $promptLookup[$parameter.Name]
            if ($definition.PSObject.Properties.Name -contains 'Prompt' -and $definition.Prompt) {
                $prompt = [string]$definition.Prompt
            }
            if ($definition.PSObject.Properties.Name -contains 'Mandatory') {
                $mandatory = [bool]$definition.Mandatory
            }
            if ($definition.PSObject.Properties.Name -contains 'ValidateSet' -and $definition.ValidateSet) {
                $validateSet = @($definition.ValidateSet)
                $kind = 'ValidateSet'
            }
            if ($definition.PSObject.Properties.Name -contains 'PassSwitch' -and $definition.PassSwitch) {
                $passSwitch = [string]$definition.PassSwitch
            }
        }

        [PSCustomObject]@{
            Name        = $parameter.Name
            Prompt      = $prompt
            Kind        = $kind
            Mandatory   = $mandatory
            ValidateSet = $validateSet
            PassSwitch  = $passSwitch
            Value       = ''
            Checked     = $false
        }
    }

    return @($fields)
}

function ConvertTo-PstTui72BoundParameter {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param (
        [Parameter(Mandatory = $true)]
        [string]$FunctionName,

        [Parameter(Mandatory = $true)]
        [AllowEmptyCollection()]
        [object[]]$Field
    )

    $bound = @{}
    foreach ($item in @($Field)) {
        if (-not (Test-PstTui72CommandParameter -FunctionName $FunctionName -ParameterName $item.Name)) {
            continue
        }

        if ($item.Kind -eq 'Switch') {
            if ($item.Checked) { $bound[$item.Name] = $true }
            continue
        }

        $text = [string]$item.Value
        if ([string]::IsNullOrWhiteSpace($text)) { continue }

        if ($item.Kind -eq 'ValidateSet' -and $item.ValidateSet) {
            $text = ConvertTo-PstTui72CanonicalValidateSet -Value $text -ValidateSet @($item.ValidateSet)
            if (@($item.ValidateSet) -notcontains $text) {
                throw ("'{0}' is not a valid {1}. Enter one of: {2}." -f $text, $item.Name, (@($item.ValidateSet) -join ', '))
            }
        }

        if ($item.Name -eq 'Parameters') {
            $bound[$item.Name] = @($text.Split(',') | ForEach-Object { $_.Trim() } | Where-Object { $_ })
        }
        else {
            $bound[$item.Name] = $text
        }

        if ($item.PassSwitch -and (Test-PstTui72CommandParameter -FunctionName $FunctionName -ParameterName $item.PassSwitch)) {
            $bound[$item.PassSwitch] = $true
        }
    }

    foreach ($item in @($Field)) {
        if ($item.Mandatory -and $item.Kind -ne 'Switch') {
            if (-not $bound.ContainsKey($item.Name) -or [string]::IsNullOrWhiteSpace([string]$bound[$item.Name])) {
                throw ("'{0}' is required." -f $item.Name)
            }
        }
    }

    return $bound
}

function Test-PstTui72SupportsWhatIf {
    [CmdletBinding()]
    [OutputType([bool])]
    param (
        [Parameter(Mandatory = $true)]
        [string]$FunctionName
    )

    return Test-PstTui72CommandParameter -FunctionName $FunctionName -ParameterName 'WhatIf'
}

#endregion Module discovery

#region Console rendering

$script:PstTui72State = $null

function Test-PstTui72InteractiveHost {
    [CmdletBinding()]
    [OutputType([bool])]
    param ()

    if ($env:CI -eq 'true' -or $env:GITHUB_ACTIONS -eq 'true') { return $false }
    if (-not [Environment]::UserInteractive) { return $false }
    try {
        if ([Console]::IsInputRedirected -or [Console]::IsOutputRedirected) { return $false }
    }
    catch {
        return $false
    }
    try {
        $width = [Console]::WindowWidth
        $height = [Console]::WindowHeight
        if ($width -gt 0 -and $width -lt 40) { return $false }
        if ($height -gt 0 -and $height -lt 12) { return $false }
    }
    catch {
        return $false
    }
    return $true
}

function Test-PstTui72VirtualTerminal {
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

function Test-PstTui72TrueColor {
    [CmdletBinding()]
    [OutputType([bool])]
    param ()

    if (-not (Test-PstTui72VirtualTerminal)) { return $false }
    if ($env:COLORTERM -match 'truecolor|24bit') { return $true }
    if ($env:WT_SESSION) { return $true }
    if ($env:TERM_PROGRAM -in @('vscode', 'iTerm.app', 'Apple_Terminal')) { return $true }
    return $false
}

function Save-PstTui72ConsoleState {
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
        OutputEncoding       = $null
    }

    try { $saved.ForegroundColor = [Console]::ForegroundColor } catch { $saved.ForegroundColor = [ConsoleColor]::Gray }
    try { $saved.BackgroundColor = [Console]::BackgroundColor } catch { $saved.BackgroundColor = [ConsoleColor]::Black }
    try { $saved.CursorVisible = [Console]::CursorVisible } catch { $saved.CursorVisible = $true }
    try { $saved.TreatControlCAsInput = [Console]::TreatControlCAsInput } catch { $saved.TreatControlCAsInput = $false }
    try { $saved.OutputEncoding = [Console]::OutputEncoding } catch { $saved.OutputEncoding = $null }
    return $saved
}

function Restore-PstTui72ConsoleState {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $false)]
        [hashtable]$SavedState
    )

    $SavedState ??= @{
        ForegroundColor      = [ConsoleColor]::Gray
        BackgroundColor      = [ConsoleColor]::Black
        CursorVisible        = $true
        TreatControlCAsInput = $false
        UsedAlternateBuffer  = $false
        UsedVirtualTerminal  = $false
    }

    if ($SavedState.UsedVirtualTerminal) {
        try {
            $leaveAlt = $SavedState.UsedAlternateBuffer ? "`e[?1049l" : ''
            [Console]::Write("`e[?2026l`e[0m$leaveAlt`e[?25h")
        }
        catch {
            Write-Debug 'VT restore skipped.'
        }
    }

    try { [Console]::TreatControlCAsInput = [bool]$SavedState.TreatControlCAsInput } catch { Write-Debug 'TreatControlCAsInput restore skipped.' }
    try { [Console]::ForegroundColor = $SavedState.ForegroundColor } catch { try { [Console]::ResetColor() } catch { Write-Debug 'Foreground restore skipped.' } }
    try { [Console]::BackgroundColor = $SavedState.BackgroundColor } catch { try { [Console]::ResetColor() } catch { Write-Debug 'Background restore skipped.' } }
    try { [Console]::CursorVisible = [bool]$SavedState.CursorVisible } catch { Write-Debug 'Cursor restore skipped.' }
    if ($SavedState.ContainsKey('OutputEncoding') -and $null -ne $SavedState.OutputEncoding) {
        try { [Console]::OutputEncoding = $SavedState.OutputEncoding } catch { Write-Debug 'OutputEncoding restore skipped.' }
    }
    if (-not $SavedState.UsedVirtualTerminal) {
        try {
            [Console]::ForegroundColor = $SavedState.ForegroundColor
            [Console]::BackgroundColor = $SavedState.BackgroundColor
            [Console]::Clear()
        }
        catch {
            Write-Debug 'Background clear skipped.'
        }
    }
}

function Get-PstTui72WindowSize {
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

function Get-PstTui72AnsiColor {
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $true)]
        [ValidateSet('Title', 'Text', 'Muted', 'Accent', 'SelectFg', 'SelectBg', 'StatusFg', 'StatusBg', 'Bar')]
        [string]$Role,

        [Parameter(Mandatory = $true)]
        [bool]$UseTrueColor
    )

    if ($UseTrueColor) {
        $color = switch ($Role) {
            'Title' { $PSStyle.Foreground.FromRgb(120, 220, 255) }
            'Text' { $PSStyle.Foreground.FromRgb(230, 230, 230) }
            'Muted' { $PSStyle.Foreground.FromRgb(160, 170, 190) }
            'Accent' { $PSStyle.Foreground.FromRgb(255, 210, 90) }
            'SelectFg' { $PSStyle.Foreground.FromRgb(20, 24, 32) }
            'SelectBg' { $PSStyle.Background.FromRgb(120, 220, 255) }
            'StatusFg' { $PSStyle.Foreground.FromRgb(20, 24, 32) }
            'StatusBg' { $PSStyle.Background.FromRgb(180, 190, 210) }
            'Bar' { $PSStyle.Foreground.FromRgb(90, 200, 140) }
        }
        return $color
    }

    $color = switch ($Role) {
        'Title' { $PSStyle.Foreground.Cyan }
        'Text' { $PSStyle.Foreground.White }
        'Muted' { $PSStyle.Foreground.BrightBlack }
        'Accent' { $PSStyle.Foreground.Yellow }
        'SelectFg' { $PSStyle.Foreground.Black }
        'SelectBg' { $PSStyle.Background.Cyan }
        'StatusFg' { $PSStyle.Foreground.Black }
        'StatusBg' { $PSStyle.Background.White }
        'Bar' { $PSStyle.Foreground.Green }
    }
    return $color
}

function Write-PstTui72At {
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

        [Parameter(Mandatory = $true)]
        [bool]$UseVirtualTerminal
    )

    $Text ??= ''
    $size = Get-PstTui72WindowSize
    if ($Top -lt 0 -or $Top -ge $size.Height) { return }
    if ($Left -lt 0) { $Left = 0 }
    if ($Left -ge ($size.Width - 1)) { return }

    $max = ($size.Width - 1) - $Left
    if ($Text.Length -gt $max) {
        $Text = $Text.Substring(0, $max)
    }

    try {
        if ($UseVirtualTerminal) {
            $reset = $PSStyle.Reset
            [Console]::Write("`e[$($Top + 1);$($Left + 1)H$AnsiPrefix$Text$reset")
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

function Clear-PstTui72Screen {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true)]
        [bool]$UseVirtualTerminal
    )

    if ($UseVirtualTerminal) {
        [Console]::Write("`e[2J`e[H")
        return
    }

    $size = Get-PstTui72WindowSize
    $blank = ' ' * ($size.Width - 1)
    for ($row = 0; $row -lt $size.Height; $row++) {
        Write-PstTui72At -Left 0 -Top $row -Text $blank -UseVirtualTerminal $false
    }
}

function Write-PstTui72Box {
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
        [hashtable]$Box,

        [Parameter(Mandatory = $true)]
        [hashtable]$Theme
    )

    if ($Width -lt 4 -or $Height -lt 3) { return }

    $inner = $Width - 2
    $titleText = ''
    if (-not [string]::IsNullOrWhiteSpace($Title)) {
        $titleText = " $Title "
        if ($titleText.Length -gt $inner) {
            $titleText = $titleText.Substring(0, $inner)
        }
    }
    $remain = $inner - $titleText.Length
    $topLine = $Box.TopLeft + $titleText + ($Box.Horizontal * $remain) + $Box.TopRight
    Write-PstTui72At -Left $Left -Top $Top -Text $topLine -AnsiPrefix $Theme.TitleAnsi -ForegroundColor Cyan -BackgroundColor DarkBlue -UseVirtualTerminal $Theme.UseVirtualTerminal

    for ($row = 1; $row -lt ($Height - 1); $row++) {
        $line = $Box.Vertical + (' ' * $inner) + $Box.Vertical
        Write-PstTui72At -Left $Left -Top ($Top + $row) -Text $line -AnsiPrefix $Theme.TitleAnsi -ForegroundColor Cyan -BackgroundColor DarkBlue -UseVirtualTerminal $Theme.UseVirtualTerminal
    }

    $bottom = $Box.BottomLeft + ($Box.Horizontal * $inner) + $Box.BottomRight
    Write-PstTui72At -Left $Left -Top ($Top + $Height - 1) -Text $bottom -AnsiPrefix $Theme.TitleAnsi -ForegroundColor Cyan -BackgroundColor DarkBlue -UseVirtualTerminal $Theme.UseVirtualTerminal
}

function Read-PstTui72Key {
    [CmdletBinding()]
    [OutputType([System.ConsoleKeyInfo])]
    param ()

    while ($true) {
        if ($script:PstTui72State -and $script:PstTui72State.CancelRequested) {
            return [System.ConsoleKeyInfo]::new([char]27, [ConsoleKey]::Escape, $false, $false, $false)
        }
        if ([Console]::KeyAvailable) {
            return [Console]::ReadKey($true)
        }
        Start-Sleep -Milliseconds 40
    }
}

function Show-PstTui72Busy {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true)]
        [string]$Message,

        [Parameter(Mandatory = $true)]
        [int]$Percent,

        [Parameter(Mandatory = $true)]
        [int]$Tick,

        [Parameter(Mandatory = $true)]
        [hashtable]$Box,

        [Parameter(Mandatory = $true)]
        [hashtable]$Theme
    )

    $size = Get-PstTui72WindowSize
    $width = [Math]::Min(60, $size.Width - 4)
    $left = [int](($size.Width - $width) / 2)
    $top = [int](($size.Height - 7) / 2)
    Write-PstTui72Box -Left $left -Top $top -Width $width -Height 7 -Title 'Working' -Box $Box -Theme $Theme
    $spinner = Get-PstTui72SpinnerFrame -Index $Tick -Style Circle
    $braille = Get-PstTui72SpinnerFrame -Index $Tick -Style Braille
    $bar = Format-PstTui72ProgressBar -Percent $Percent -Width ($width - 12) -Ascii:(-not $Theme.UseVirtualTerminal)
    Write-PstTui72At -Left ($left + 2) -Top ($top + 2) -Text (Format-PstTui72Pad -Text " $spinner $braille  $Message" -Width ($width - 4)) -AnsiPrefix $Theme.TextAnsi -ForegroundColor White -BackgroundColor DarkBlue -UseVirtualTerminal $Theme.UseVirtualTerminal
    Write-PstTui72At -Left ($left + 2) -Top ($top + 4) -Text (Format-PstTui72Pad -Text $bar -Width ($width - 4)) -AnsiPrefix $Theme.BarAnsi -ForegroundColor Yellow -BackgroundColor DarkBlue -UseVirtualTerminal $Theme.UseVirtualTerminal
}

#endregion Console rendering

#region Interactive application

function Get-PstTui72StatusHint {
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $true)]
        [string]$Screen
    )

    switch ($Screen) {
        'Main' { return 'Up/Down Move  Enter Open  Esc Quit' }
        'Verb' { return 'Up/Down Move  Enter Open  Esc Back' }
        'Function' { return 'Up/Down Move  Enter Help  Esc Back' }
        'Detail' { return 'Enter Params  Esc Back' }
        'Parameter' { return 'Up/Down Move  Space Tick  Enter Edit  Tab Next  Esc Back' }
        'Input' { return 'Type value  Enter Accept  Esc Cancel' }
        'Radio' { return 'Up/Down Choose  Enter Accept  Esc Cancel' }
        'Confirm' { return 'Left/Right Choose  Enter Accept  Esc Cancel' }
        'Preview' { return 'Enter Continue  Esc Back' }
        'Output' { return 'Any key returns to the menu' }
        default { return 'Arrows Move  Enter Select  Esc Back  Ctrl+C Quit' }
    }
}

function Show-PstTui72Frame {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true)]
        [hashtable]$App
    )

    $size = Get-PstTui72WindowSize
    $theme = $App.Theme
    Clear-PstTui72Screen -UseVirtualTerminal $theme.UseVirtualTerminal
    Write-PstTui72Box -Left 0 -Top 0 -Width ($size.Width - 1) -Height ($size.Height - 2) -Title 'MyPowerShellTemplates  PS 7 TUI' -Box $App.Box -Theme $theme

    Write-PstTui72At -Left 2 -Top 1 -Text (Format-PstTui72Pad -Text (' ' + $App.Breadcrumb) -Width ($size.Width - 5)) -AnsiPrefix $theme.AccentAnsi -ForegroundColor Yellow -BackgroundColor DarkBlue -UseVirtualTerminal $theme.UseVirtualTerminal

    $contentTop = 3
    $contentHeight = $size.Height - 7
    $contentWidth = $size.Width - 5

    $writeItem = {
        param($Row, $Selected, $Label)
        $prefix = $Selected ? '> ' : '  '
        $ansi = $Selected ? ($theme.SelectFgAnsi + $theme.SelectBgAnsi) : $theme.TextAnsi
        $fg = $Selected ? [ConsoleColor]::Black : [ConsoleColor]::White
        $bg = $Selected ? [ConsoleColor]::Cyan : [ConsoleColor]::DarkBlue
        $line = Format-PstTui72Pad -Text ($prefix + $Label) -Width $contentWidth
        Write-PstTui72At -Left 2 -Top $Row -Text $line -AnsiPrefix $ansi -ForegroundColor $fg -BackgroundColor $bg -UseVirtualTerminal $theme.UseVirtualTerminal
    }

    switch ($App.Screen) {
        'Main' {
            $items = @($App.MainItems)
            for ($i = 0; $i -lt $items.Count; $i++) {
                & $writeItem ($contentTop + $i) ($i -eq $App.SelectedIndex) $items[$i]
            }
        }
        'Verb' {
            $groups = @($App.Groups)
            for ($i = 0; $i -lt $groups.Count; $i++) {
                $label = '{0}  ({1})' -f $groups[$i].Verb, @($groups[$i].Functions).Count
                & $writeItem ($contentTop + $i) ($i -eq $App.SelectedIndex) $label
            }
        }
        'Function' {
            $functions = @($App.VisibleFunctions)
            $visible = [Math]::Max(1, $contentHeight - 4)
            if ($App.SelectedIndex -lt $App.ScrollOffset) { $App.ScrollOffset = $App.SelectedIndex }
            if ($App.SelectedIndex -ge ($App.ScrollOffset + $visible)) { $App.ScrollOffset = $App.SelectedIndex - $visible + 1 }
            for ($row = 0; $row -lt $visible; $row++) {
                $index = $App.ScrollOffset + $row
                if ($index -ge $functions.Count) { break }
                $item = $functions[$index]
                $label = '{0,-24} {1}' -f $item.Name, $item.Synopsis
                & $writeItem ($contentTop + $row) ($index -eq $App.SelectedIndex) $label
            }
            $synopsis = $functions.Count -gt 0 ? [string]$functions[$App.SelectedIndex].Synopsis : ''
            Write-PstTui72At -Left 2 -Top ($contentTop + $visible + 1) -Text (Format-PstTui72Pad -Text ('Synopsis: ' + $synopsis) -Width $contentWidth) -AnsiPrefix $theme.AccentAnsi -ForegroundColor Yellow -BackgroundColor DarkBlue -UseVirtualTerminal $theme.UseVirtualTerminal
        }
        'Detail' {
            $helpLines = @($App.HelpLines)
            $max = [Math]::Min($helpLines.Count, $contentHeight)
            for ($i = 0; $i -lt $max; $i++) {
                Write-PstTui72At -Left 2 -Top ($contentTop + $i) -Text (Format-PstTui72Pad -Text $helpLines[$i] -Width $contentWidth) -AnsiPrefix $theme.TextAnsi -ForegroundColor White -BackgroundColor DarkBlue -UseVirtualTerminal $theme.UseVirtualTerminal
            }
        }
        'Parameter' {
            $fields = @($App.Fields)
            $actions = @('Preview command', 'Run -WhatIf', 'Run for real', 'Back')
            $total = $fields.Count + $actions.Count
            for ($i = 0; $i -lt $total; $i++) {
                if ($i -lt $fields.Count) {
                    $field = $fields[$i]
                    $mark = '[ ]'
                    $valueText = [string]$field.Value
                    if ($field.Kind -eq 'Switch') {
                        $mark = $field.Checked ? '[x]' : '[ ]'
                        $valueText = ''
                    }
                    elseif ($field.Kind -eq 'ValidateSet') {
                        $mark = [string]::IsNullOrWhiteSpace($valueText) ? '( )' : '(*)'
                    }
                    $req = $field.Mandatory ? '*' : ''
                    $label = '{0} {1}{2}  {3}' -f $mark, $field.Name, $req, $valueText
                }
                else {
                    $label = $actions[$i - $fields.Count]
                }
                & $writeItem ($contentTop + $i) ($i -eq $App.SelectedIndex) $label
            }
        }
        'Input' {
            Write-PstTui72At -Left 2 -Top $contentTop -Text (Format-PstTui72Pad -Text $App.InputPrompt -Width $contentWidth) -AnsiPrefix $theme.AccentAnsi -ForegroundColor Yellow -BackgroundColor DarkBlue -UseVirtualTerminal $theme.UseVirtualTerminal
            Write-PstTui72At -Left 2 -Top ($contentTop + 2) -Text (Format-PstTui72Pad -Text ($App.InputBuffer + '█') -Width $contentWidth) -AnsiPrefix ($theme.SelectFgAnsi + $theme.SelectBgAnsi) -ForegroundColor Black -BackgroundColor Gray -UseVirtualTerminal $theme.UseVirtualTerminal
        }
        'Radio' {
            $choices = @($App.RadioItems)
            for ($i = 0; $i -lt $choices.Count; $i++) {
                $mark = $i -eq $App.RadioIndex ? '(*)' : '( )'
                & $writeItem ($contentTop + $i) ($i -eq $App.SelectedIndex) ('{0} {1}' -f $mark, $choices[$i])
            }
        }
        'Confirm' {
            Write-PstTui72At -Left 2 -Top $contentTop -Text (Format-PstTui72Pad -Text $App.ConfirmPrompt -Width $contentWidth) -AnsiPrefix $theme.AccentAnsi -ForegroundColor Yellow -BackgroundColor DarkBlue -UseVirtualTerminal $theme.UseVirtualTerminal
            $choices = @('Yes', 'No')
            for ($i = 0; $i -lt $choices.Count; $i++) {
                $mark = $i -eq $App.RadioIndex ? '(*)' : '( )'
                & $writeItem ($contentTop + 2 + $i) ($i -eq $App.RadioIndex) ('{0} {1}' -f $mark, $choices[$i])
            }
        }
        'Preview' {
            Write-PstTui72At -Left 2 -Top $contentTop -Text (Format-PstTui72Pad -Text 'Command preview:' -Width $contentWidth) -AnsiPrefix $theme.AccentAnsi -ForegroundColor Yellow -BackgroundColor DarkBlue -UseVirtualTerminal $theme.UseVirtualTerminal
            Write-PstTui72At -Left 2 -Top ($contentTop + 2) -Text (Format-PstTui72Pad -Text $App.CommandPreview -Width $contentWidth) -AnsiPrefix $theme.TextAnsi -ForegroundColor White -BackgroundColor DarkBlue -UseVirtualTerminal $theme.UseVirtualTerminal
        }
        'Output' {
            $lines = @($App.OutputLines)
            $max = [Math]::Min($lines.Count, $contentHeight)
            for ($i = 0; $i -lt $max; $i++) {
                Write-PstTui72At -Left 2 -Top ($contentTop + $i) -Text (Format-PstTui72Pad -Text $lines[$i] -Width $contentWidth) -AnsiPrefix $theme.TextAnsi -ForegroundColor White -BackgroundColor DarkBlue -UseVirtualTerminal $theme.UseVirtualTerminal
            }
        }
    }

    $status = ' ' + (Get-PstTui72StatusHint -Screen $App.Screen)
    if (-not [string]::IsNullOrWhiteSpace($App.StatusMessage)) {
        $status = ' ' + $App.StatusMessage + '  |  ' + (Get-PstTui72StatusHint -Screen $App.Screen)
    }
    Write-PstTui72At -Left 0 -Top ($size.Height - 1) -Text (Format-PstTui72Pad -Text $status -Width ($size.Width - 1)) -AnsiPrefix ($theme.StatusFgAnsi + $theme.StatusBgAnsi) -ForegroundColor Black -BackgroundColor Gray -UseVirtualTerminal $theme.UseVirtualTerminal
}

function Read-PstTui72InputValue {
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $true)]
        [hashtable]$App,

        [Parameter(Mandatory = $true)]
        [string]$Prompt,

        [Parameter(Mandatory = $false)]
        [AllowEmptyString()]
        [string]$Initial = ''
    )

    $App.Screen = 'Input'
    $App.InputPrompt = $Prompt
    $App.InputBuffer = $Initial
    $App.StatusMessage = ''

    while ($true) {
        Show-PstTui72Frame -App $App
        $key = Read-PstTui72Key
        if ($App.CancelRequested -or $key.Key -eq [ConsoleKey]::Escape) { return $null }
        if ($key.Key -eq [ConsoleKey]::Enter) { return $App.InputBuffer }
        if ($key.Key -eq [ConsoleKey]::Backspace) {
            if ($App.InputBuffer.Length -gt 0) {
                $App.InputBuffer = $App.InputBuffer.Substring(0, $App.InputBuffer.Length - 1)
            }
            continue
        }
        if (-not [char]::IsControl($key.KeyChar)) {
            $App.InputBuffer += $key.KeyChar
        }
    }
}

function Read-PstTui72RadioValue {
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $true)]
        [hashtable]$App,

        [Parameter(Mandatory = $true)]
        [string[]]$Items,

        [Parameter(Mandatory = $false)]
        [int]$StartIndex = 0
    )

    $App.Screen = 'Radio'
    $App.RadioItems = @($Items)
    $App.RadioIndex = Resolve-PstTui72RadioIndex -Index $StartIndex -Count $Items.Count
    $App.SelectedIndex = $App.RadioIndex

    while ($true) {
        Show-PstTui72Frame -App $App
        $key = Read-PstTui72Key
        if ($App.CancelRequested -or $key.Key -eq [ConsoleKey]::Escape) { return $null }
        if ($key.Key -eq [ConsoleKey]::UpArrow) {
            $App.SelectedIndex = Move-PstTui72MenuIndex -Index $App.SelectedIndex -Count $Items.Count -Delta -1
            $App.RadioIndex = $App.SelectedIndex
        }
        elseif ($key.Key -eq [ConsoleKey]::DownArrow -or $key.Key -eq [ConsoleKey]::Tab) {
            $App.SelectedIndex = Move-PstTui72MenuIndex -Index $App.SelectedIndex -Count $Items.Count -Delta 1
            $App.RadioIndex = $App.SelectedIndex
        }
        elseif ($key.Key -eq [ConsoleKey]::Spacebar) {
            $App.RadioIndex = $App.SelectedIndex
        }
        elseif ($key.Key -eq [ConsoleKey]::Enter) {
            return $Items[$App.RadioIndex]
        }
    }
}

function Read-PstTui72Confirm {
    [CmdletBinding()]
    [OutputType([bool])]
    param (
        [Parameter(Mandatory = $true)]
        [hashtable]$App,

        [Parameter(Mandatory = $true)]
        [string]$Prompt
    )

    $App.Screen = 'Confirm'
    $App.ConfirmPrompt = $Prompt
    $App.RadioIndex = 1

    while ($true) {
        Show-PstTui72Frame -App $App
        $key = Read-PstTui72Key
        if ($App.CancelRequested -or $key.Key -eq [ConsoleKey]::Escape) { return $false }
        if ($key.Key -in @([ConsoleKey]::LeftArrow, [ConsoleKey]::UpArrow)) {
            $App.RadioIndex = Move-PstTui72MenuIndex -Index $App.RadioIndex -Count 2 -Delta -1
        }
        elseif ($key.Key -in @([ConsoleKey]::RightArrow, [ConsoleKey]::DownArrow, [ConsoleKey]::Tab)) {
            $App.RadioIndex = Move-PstTui72MenuIndex -Index $App.RadioIndex -Count 2 -Delta 1
        }
        elseif ($key.Key -in @([ConsoleKey]::Enter, [ConsoleKey]::Spacebar)) {
            return ($App.RadioIndex -eq 0)
        }
    }
}

function Invoke-PstTui72BoundCommand {
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $true)]
        [string]$FunctionName,

        [Parameter(Mandatory = $true)]
        [hashtable]$BoundParameter,

        [Parameter(Mandatory = $false)]
        [switch]$AsWhatIf
    )

    $safe = @{}
    foreach ($key in @($BoundParameter.Keys)) {
        if (Test-PstTui72CommandParameter -FunctionName $FunctionName -ParameterName $key) {
            $safe[$key] = $BoundParameter[$key]
        }
    }
    if ($AsWhatIf -and (Test-PstTui72SupportsWhatIf -FunctionName $FunctionName)) {
        $safe['WhatIf'] = $true
    }

    return (& $FunctionName @safe *>&1 | Out-String)
}

function Show-PstTui72Application {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $false)]
        [string]$Path
    )

    $saved = Save-PstTui72ConsoleState
    $cancelHandler = $null
    $script:PstTui72State = @{ CancelRequested = $false }
    $useVt = Test-PstTui72VirtualTerminal
    $useTrueColor = Test-PstTui72TrueColor

    try {
        Import-PstTui72Module -Path $Path

        try { [Console]::TreatControlCAsInput = $true } catch { Write-Debug 'TreatControlCAsInput enable skipped.' }
        try { [Console]::CursorVisible = $false } catch { Write-Debug 'Cursor hide skipped.' }
        try { [Console]::OutputEncoding = [System.Text.UTF8Encoding]::new($false) } catch { Write-Debug 'UTF-8 output encoding switch skipped.' }

        if ($useVt) {
            $saved.UsedVirtualTerminal = $true
            $saved.UsedAlternateBuffer = $true
            [Console]::Write("`e[?1049h`e[?25l")
        }
        else {
            try {
                [Console]::BackgroundColor = [ConsoleColor]::DarkBlue
                [Console]::ForegroundColor = [ConsoleColor]::White
                [Console]::Clear()
            }
            catch {
                Write-Debug 'Console colour init skipped.'
            }
        }

        $cancelHandler = [ConsoleCancelEventHandler] {
            param($EventSender, $CancelEventArgs)
            $null = $EventSender
            $CancelEventArgs.Cancel = $true
            if ($script:PstTui72State) {
                $script:PstTui72State.CancelRequested = $true
            }
        }
        try { [Console]::add_CancelKeyPress($cancelHandler) } catch { $cancelHandler = $null }

        $theme = @{
            UseVirtualTerminal = $useVt
            UseTrueColor       = $useTrueColor
            TitleAnsi          = $useVt ? (Get-PstTui72AnsiColor -Role Title -UseTrueColor $useTrueColor) : ''
            TextAnsi           = $useVt ? (Get-PstTui72AnsiColor -Role Text -UseTrueColor $useTrueColor) : ''
            AccentAnsi         = $useVt ? (Get-PstTui72AnsiColor -Role Accent -UseTrueColor $useTrueColor) : ''
            SelectFgAnsi       = $useVt ? (Get-PstTui72AnsiColor -Role SelectFg -UseTrueColor $useTrueColor) : ''
            SelectBgAnsi       = $useVt ? (Get-PstTui72AnsiColor -Role SelectBg -UseTrueColor $useTrueColor) : ''
            StatusFgAnsi       = $useVt ? (Get-PstTui72AnsiColor -Role StatusFg -UseTrueColor $useTrueColor) : ''
            StatusBgAnsi       = $useVt ? (Get-PstTui72AnsiColor -Role StatusBg -UseTrueColor $useTrueColor) : ''
            BarAnsi            = $useVt ? (Get-PstTui72AnsiColor -Role Bar -UseTrueColor $useTrueColor) : ''
        }

        $box = Get-PstTui72BoxDrawingSet -ForceAscii:(-not $useVt)
        Show-PstTui72Busy -Message 'Discovering public functions' -Percent 10 -Tick 0 -Box $box -Theme $theme
        $catalog = @(Get-PstTui72Catalog)
        Show-PstTui72Busy -Message 'Grouping by verb' -Percent 55 -Tick 2 -Box $box -Theme $theme
        $groups = @(Get-PstTui72VerbGroup -Catalog $catalog)
        Show-PstTui72Busy -Message 'Ready' -Percent 100 -Tick 4 -Box $box -Theme $theme
        Start-Sleep -Milliseconds 180

        $app = @{
            Box              = $box
            Theme            = $theme
            Screen           = 'Main'
            Breadcrumb       = 'Main'
            SelectedIndex    = 0
            ScrollOffset     = 0
            StatusMessage    = ''
            Catalog          = $catalog
            Groups           = $groups
            MainItems        = @('Browse by verb', 'All functions', 'Quit')
            VisibleFunctions = @()
            CurrentFunction  = ''
            HelpLines        = @()
            Fields           = @()
            InputPrompt      = ''
            InputBuffer      = ''
            RadioItems       = @()
            RadioIndex       = 0
            ConfirmPrompt    = ''
            CommandPreview   = ''
            OutputLines      = @()
            BoundParameter   = @{}
            CancelRequested  = $false
            CurrentVerb      = ''
            LastWidth        = (Get-PstTui72WindowSize).Width
            LastHeight       = (Get-PstTui72WindowSize).Height
        }

        $running = $true
        while ($running) {
            if ($script:PstTui72State.CancelRequested) {
                $running = $false
                break
            }

            $size = Get-PstTui72WindowSize
            if ($size.Width -ne $app.LastWidth -or $size.Height -ne $app.LastHeight) {
                $app.LastWidth = $size.Width
                $app.LastHeight = $size.Height
                $app.StatusMessage = 'Terminal resized'
            }

            Show-PstTui72Frame -App $app
            $key = Read-PstTui72Key

            if ($key.Key -eq [ConsoleKey]::C -and ($key.Modifiers -band [ConsoleModifiers]::Control)) {
                $running = $false
                break
            }

            switch ($app.Screen) {
                'Main' {
                    if ($key.Key -eq [ConsoleKey]::UpArrow) {
                        $app.SelectedIndex = Move-PstTui72MenuIndex -Index $app.SelectedIndex -Count $app.MainItems.Count -Delta -1
                    }
                    elseif ($key.Key -in @([ConsoleKey]::DownArrow, [ConsoleKey]::Tab)) {
                        $app.SelectedIndex = Move-PstTui72MenuIndex -Index $app.SelectedIndex -Count $app.MainItems.Count -Delta 1
                    }
                    elseif ($key.Key -in @([ConsoleKey]::Escape, [ConsoleKey]::Q)) {
                        $running = $false
                    }
                    elseif ($key.Key -eq [ConsoleKey]::Enter) {
                        if ($app.SelectedIndex -eq 0) {
                            $app.Screen = 'Verb'
                            $app.Breadcrumb = 'Main > Verb'
                            $app.SelectedIndex = 0
                        }
                        elseif ($app.SelectedIndex -eq 1) {
                            $app.VisibleFunctions = @($app.Catalog)
                            $app.Screen = 'Function'
                            $app.Breadcrumb = 'Main > All functions'
                            $app.SelectedIndex = 0
                            $app.ScrollOffset = 0
                        }
                        else {
                            $running = $false
                        }
                    }
                }
                'Verb' {
                    $count = @($app.Groups).Count
                    if ($key.Key -eq [ConsoleKey]::UpArrow) {
                        $app.SelectedIndex = Move-PstTui72MenuIndex -Index $app.SelectedIndex -Count $count -Delta -1
                    }
                    elseif ($key.Key -in @([ConsoleKey]::DownArrow, [ConsoleKey]::Tab)) {
                        $app.SelectedIndex = Move-PstTui72MenuIndex -Index $app.SelectedIndex -Count $count -Delta 1
                    }
                    elseif ($key.Key -eq [ConsoleKey]::Escape) {
                        $app.Screen = 'Main'
                        $app.Breadcrumb = 'Main'
                        $app.SelectedIndex = 0
                    }
                    elseif ($key.Key -eq [ConsoleKey]::Enter -and $count -gt 0) {
                        $group = $app.Groups[$app.SelectedIndex]
                        $app.CurrentVerb = $group.Verb
                        $app.VisibleFunctions = @($group.Functions)
                        $app.Screen = 'Function'
                        $app.Breadcrumb = 'Main > Verb > ' + $group.Verb
                        $app.SelectedIndex = 0
                        $app.ScrollOffset = 0
                    }
                }
                'Function' {
                    $count = @($app.VisibleFunctions).Count
                    if ($key.Key -eq [ConsoleKey]::UpArrow) {
                        $app.SelectedIndex = Move-PstTui72MenuIndex -Index $app.SelectedIndex -Count $count -Delta -1
                    }
                    elseif ($key.Key -in @([ConsoleKey]::DownArrow, [ConsoleKey]::Tab)) {
                        $app.SelectedIndex = Move-PstTui72MenuIndex -Index $app.SelectedIndex -Count $count -Delta 1
                    }
                    elseif ($key.Key -eq [ConsoleKey]::Escape) {
                        if ($app.Breadcrumb -like '*All functions*') {
                            $app.Screen = 'Main'
                            $app.Breadcrumb = 'Main'
                            $app.SelectedIndex = 1
                        }
                        else {
                            $app.Screen = 'Verb'
                            $app.Breadcrumb = 'Main > Verb'
                            $app.SelectedIndex = 0
                        }
                    }
                    elseif ($key.Key -eq [ConsoleKey]::Enter -and $count -gt 0) {
                        $selected = $app.VisibleFunctions[$app.SelectedIndex]
                        $app.CurrentFunction = $selected.Name
                        Show-PstTui72Busy -Message ('Loading help for ' + $selected.Name) -Percent 40 -Tick 3 -Box $app.Box -Theme $app.Theme
                        $app.HelpLines = @(Get-PstTui72FunctionHelpText -FunctionName $selected.Name)
                        $app.Screen = 'Detail'
                        $app.Breadcrumb = $app.Breadcrumb + ' > ' + $selected.Name
                    }
                }
                'Detail' {
                    if ($key.Key -eq [ConsoleKey]::Escape) {
                        $app.Screen = 'Function'
                        $app.Breadcrumb = $app.Breadcrumb -replace ' > [^>]+$', ''
                    }
                    elseif ($key.Key -in @([ConsoleKey]::Enter, [ConsoleKey]::Tab)) {
                        Show-PstTui72Busy -Message 'Reading command parameters' -Percent 70 -Tick 5 -Box $app.Box -Theme $app.Theme
                        $app.Fields = @(Get-PstTui72ParameterField -FunctionName $app.CurrentFunction)
                        $app.Screen = 'Parameter'
                        $app.SelectedIndex = 0
                        $app.StatusMessage = ''
                    }
                }
                'Parameter' {
                    $fields = @($app.Fields)
                    $total = $fields.Count + 4
                    if ($key.Key -eq [ConsoleKey]::UpArrow) {
                        $app.SelectedIndex = Move-PstTui72MenuIndex -Index $app.SelectedIndex -Count $total -Delta -1
                    }
                    elseif ($key.Key -in @([ConsoleKey]::DownArrow, [ConsoleKey]::Tab)) {
                        $app.SelectedIndex = Move-PstTui72MenuIndex -Index $app.SelectedIndex -Count $total -Delta 1
                    }
                    elseif ($key.Key -eq [ConsoleKey]::Escape) {
                        $app.Screen = 'Detail'
                        $app.SelectedIndex = 0
                    }
                    elseif ($key.Key -eq [ConsoleKey]::Spacebar -and $app.SelectedIndex -lt $fields.Count) {
                        $field = $fields[$app.SelectedIndex]
                        if ($field.Kind -eq 'Switch') {
                            $field.Checked = -not [bool]$field.Checked
                        }
                    }
                    elseif ($key.Key -eq [ConsoleKey]::Enter) {
                        if ($app.SelectedIndex -lt $fields.Count) {
                            $field = $fields[$app.SelectedIndex]
                            if ($field.Kind -eq 'Switch') {
                                $field.Checked = -not [bool]$field.Checked
                            }
                            elseif ($field.Kind -eq 'ValidateSet') {
                                $start = 0
                                for ($i = 0; $i -lt @($field.ValidateSet).Count; $i++) {
                                    if ($field.ValidateSet[$i] -eq $field.Value) { $start = $i }
                                }
                                $choice = Read-PstTui72RadioValue -App $app -Items @($field.ValidateSet) -StartIndex $start
                                $app.Screen = 'Parameter'
                                if ($null -ne $choice) { $field.Value = $choice }
                            }
                            else {
                                $edited = Read-PstTui72InputValue -App $app -Prompt $field.Prompt -Initial ([string]$field.Value)
                                $app.Screen = 'Parameter'
                                if ($null -ne $edited) { $field.Value = $edited }
                            }
                        }
                        else {
                            $action = $app.SelectedIndex - $fields.Count
                            if ($action -eq 3) {
                                $app.Screen = 'Detail'
                                $app.SelectedIndex = 0
                            }
                            else {
                                try {
                                    $bound = ConvertTo-PstTui72BoundParameter -FunctionName $app.CurrentFunction -Field $fields
                                    $app.BoundParameter = $bound
                                    $preview = Format-PstTui72CommandLine -FunctionName $app.CurrentFunction -BoundParameter $bound
                                    $app.CommandPreview = $preview
                                    if ($action -eq 0) {
                                        $app.Screen = 'Preview'
                                    }
                                    elseif ($action -eq 1) {
                                        if (-not (Test-PstTui72SupportsWhatIf -FunctionName $app.CurrentFunction)) {
                                            $app.StatusMessage = 'This command does not support -WhatIf.'
                                        }
                                        else {
                                            Show-PstTui72Busy -Message 'Running -WhatIf' -Percent 80 -Tick 6 -Box $app.Box -Theme $app.Theme
                                            Restore-PstTui72ConsoleState -SavedState $saved
                                            try { [Console]::CursorVisible = $true } catch { Write-Debug 'Cursor show skipped.' }
                                            $result = Invoke-PstTui72BoundCommand -FunctionName $app.CurrentFunction -BoundParameter $bound -AsWhatIf
                                            $app.OutputLines = @($result -split '\r?\n')
                                            if ($useVt) {
                                                $saved.UsedAlternateBuffer = $true
                                                [Console]::Write("`e[?1049h`e[?25l")
                                            }
                                            $app.Screen = 'Output'
                                        }
                                    }
                                    elseif ($action -eq 2) {
                                        $ok = Read-PstTui72Confirm -App $app -Prompt ('Run for real? ' + $preview)
                                        $app.Screen = 'Parameter'
                                        if ($ok) {
                                            Show-PstTui72Busy -Message ('Running ' + $app.CurrentFunction) -Percent 90 -Tick 7 -Box $app.Box -Theme $app.Theme
                                            Restore-PstTui72ConsoleState -SavedState $saved
                                            try { [Console]::CursorVisible = $true } catch { Write-Debug 'Cursor show skipped.' }
                                            $result = Invoke-PstTui72BoundCommand -FunctionName $app.CurrentFunction -BoundParameter $bound
                                            $app.OutputLines = @($result -split '\r?\n')
                                            if ($useVt) {
                                                $saved.UsedAlternateBuffer = $true
                                                [Console]::Write("`e[?1049h`e[?25l")
                                            }
                                            $app.Screen = 'Output'
                                        }
                                    }
                                }
                                catch {
                                    $app.StatusMessage = $_.Exception.Message
                                    $app.Screen = 'Parameter'
                                }
                            }
                        }
                    }
                }
                'Preview' {
                    if ($key.Key -in @([ConsoleKey]::Escape, [ConsoleKey]::Enter)) {
                        $app.Screen = 'Parameter'
                    }
                }
                'Output' {
                    $app.Screen = 'Parameter'
                }
            }
        }
    }
    catch {
        Restore-PstTui72ConsoleState -SavedState $saved
        throw
    }
    finally {
        if ($cancelHandler) {
            try { [Console]::remove_CancelKeyPress($cancelHandler) } catch { Write-Debug 'CancelKeyPress handler removal skipped.' }
        }
        Restore-PstTui72ConsoleState -SavedState $saved
        $script:PstTui72State = $null
    }
}

#endregion Interactive application

#region Entry point

$script:PstTui72IsDotSourced = ($MyInvocation.InvocationName -eq '.')
if ($script:PstTui72IsDotSourced) {
    return
}

if ($SkipInteractive -or -not (Test-PstTui72InteractiveHost)) {
    Write-Output 'Show-PstInteractiveTui72 requires an interactive console. See docs/INTERACTIVE-TUI.md.'
    return
}

Show-PstTui72Application -Path $ModulePath

#endregion Entry point
