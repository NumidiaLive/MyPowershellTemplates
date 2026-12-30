#requires -version 5.1
<#
.SYNOPSIS
    Windows PowerShell 5.1 compatible interactive retro TUI for MyPowerShellTemplates.

.DESCRIPTION
    Keyboard-driven, pre-GUI style console browser for the module's current public
    template functions. Navigate with arrows, Enter, Esc, Space, and Tab. The example
    discovers functions through Get-PstPublicFunction, prompts only for parameters
    each command actually defines, previews the command line, runs -WhatIf first when
    the command supports ShouldProcess, and optionally runs for real after confirmation.

    This script is an example. It is not exported by the module and is not packaged
    for the PowerShell Gallery.

    Dot-source the script to load helper functions without starting the interactive UI:
        . ./Examples/InteractiveTui/Show-PstInteractiveTui51.ps1

.PARAMETER ModulePath
    Optional path to MyPowerShellTemplates.psd1. Defaults to the repo module next to
    this example.

.PARAMETER SkipInteractive
    Parse and initialise only. Used by automated tests and non-interactive hosts.

.EXAMPLE
    Import-Module ./src/MyPowerShellTemplates/MyPowerShellTemplates.psd1 -Force
    ./Examples/InteractiveTui/Show-PstInteractiveTui51.ps1

    Starts the Windows PowerShell 5.1 compatible TUI.

.EXAMPLE
    ./Examples/InteractiveTui/Show-PstInteractiveTui51.ps1 -SkipInteractive

    Loads the example without opening the interactive console UI.

.NOTES
    Version:        1.0
    Author:         numidia
    Creation Date:  2026-12-29
    Purpose/Change: Interactive retro TUI example for Windows PowerShell 5.1
#>
[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingWriteHost', '', Justification = 'Interactive TUI example writes directly to the console; [Console]::Write is used for rendering.')]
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

function Get-PstTui51BoxDrawingSet {
    <#
    .SYNOPSIS
        Returns box-drawing characters, falling back to ASCII when encoding cannot round-trip them.
    #>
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
        Horizontal  = [string][char]0x2500
        Vertical    = [string][char]0x2502
        TopLeft     = [string][char]0x250C
        TopRight    = [string][char]0x2510
        BottomLeft  = [string][char]0x2514
        BottomRight = [string][char]0x2518
        TeeLeft     = [string][char]0x251C
        TeeRight    = [string][char]0x2524
        Cross       = [string][char]0x253C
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

function Move-PstTui51MenuIndex {
    <#
    .SYNOPSIS
        Moves a menu selection index by Delta and wraps at the ends.
    #>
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

    $next = $Index + $Delta
    while ($next -lt 0) {
        $next += $Count
    }
    while ($next -ge $Count) {
        $next -= $Count
    }
    return $next
}

function Resolve-PstTui51RadioIndex {
    <#
    .SYNOPSIS
        Clamps a radio/single-select index into the valid range.
    #>
    [CmdletBinding()]
    [OutputType([int])]
    param (
        [Parameter(Mandatory = $true)]
        [int]$Index,

        [Parameter(Mandatory = $true)]
        [int]$Count
    )

    if ($Count -le 0) {
        return 0
    }
    if ($Index -lt 0) {
        return 0
    }
    if ($Index -ge $Count) {
        return ($Count - 1)
    }
    return $Index
}

function Switch-PstTui51CheckedItem {
    <#
    .SYNOPSIS
        Toggles one checkbox in a boolean array and returns a copy.
    #>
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

function Format-PstTui51ProgressBar {
    <#
    .SYNOPSIS
        Renders a classic ASCII progress bar such as [#####-----]  50%.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $true)]
        [int]$Percent,

        [Parameter(Mandatory = $false)]
        [int]$Width = 20
    )

    if ($Percent -lt 0) { $Percent = 0 }
    if ($Percent -gt 100) { $Percent = 100 }
    if ($Width -lt 4) { $Width = 4 }

    $filled = [int][Math]::Floor(($Percent / 100.0) * $Width)
    if ($filled -gt $Width) { $filled = $Width }
    $empty = $Width - $filled
    $bar = ('#' * $filled) + ('-' * $empty)
    return ('[{0}] {1,3}%' -f $bar, $Percent)
}

function Get-PstTui51SpinnerFrame {
    <#
    .SYNOPSIS
        Returns a classic ASCII spinner frame for the given tick index.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $true)]
        [int]$Index
    )

    $frames = @('|', '/', '-', '\')
    $safe = $Index % $frames.Count
    if ($safe -lt 0) {
        $safe += $frames.Count
    }
    return $frames[$safe]
}

function Format-PstTui51Pad {
    <#
    .SYNOPSIS
        Pads or truncates text to an exact display width.
    #>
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

    if ($null -eq $Text) {
        $Text = ''
    }
    if ($Width -le 0) {
        return ''
    }
    if ($Text.Length -gt $Width) {
        if ($Width -le 1) {
            return $Text.Substring(0, $Width)
        }
        return ($Text.Substring(0, $Width - 1) + '>')
    }
    return $Text.PadRight($Width)
}

function Get-PstTui51VerbName {
    <#
    .SYNOPSIS
        Returns the verb portion of a Verb-Noun command name.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $true)]
        [string]$Name
    )

    $dash = $Name.IndexOf('-')
    if ($dash -gt 0) {
        return $Name.Substring(0, $dash)
    }
    return $Name
}

function Get-PstTui51VerbGroup {
    <#
    .SYNOPSIS
        Groups catalog items by command verb.
    #>
    [CmdletBinding()]
    [OutputType([object[]])]
    param (
        [Parameter(Mandatory = $true)]
        [AllowEmptyCollection()]
        [object[]]$Catalog
    )

    $buckets = @{}
    foreach ($item in @($Catalog)) {
        $verb = Get-PstTui51VerbName -Name ([string]$item.Name)
        if (-not $buckets.ContainsKey($verb)) {
            $buckets[$verb] = New-Object System.Collections.ArrayList
        }
        [void]$buckets[$verb].Add($item)
    }

    $groups = @()
    foreach ($verb in @($buckets.Keys | Sort-Object)) {
        $groups += [PSCustomObject]@{
            Verb      = $verb
            Functions = @($buckets[$verb] | Sort-Object -Property Name)
        }
    }
    return $groups
}

function Test-PstTui51CommandParameter {
    <#
    .SYNOPSIS
        Returns $true when the named command actually defines ParameterName.
    #>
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

function Get-PstTui51CommonParameterName {
    <#
    .SYNOPSIS
        Returns common and optional common parameter names that the TUI should not prompt for.
    #>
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

function Format-PstTui51CommandLine {
    <#
    .SYNOPSIS
        Builds a preview command line from a function name and bound parameter hashtable.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $true)]
        [string]$FunctionName,

        [Parameter(Mandatory = $false)]
        [hashtable]$BoundParameter
    )

    if ($null -eq $BoundParameter) {
        $BoundParameter = @{}
    }

    $parts = New-Object System.Collections.ArrayList
    [void]$parts.Add($FunctionName)

    foreach ($key in @($BoundParameter.Keys | Sort-Object)) {
        $value = $BoundParameter[$key]
        if ($value -is [switch] -or $value -is [bool]) {
            if ([bool]$value) {
                [void]$parts.Add("-$key")
            }
            continue
        }
        if ($null -eq $value) {
            continue
        }
        $text = [string]$value
        if ([string]::IsNullOrWhiteSpace($text)) {
            continue
        }
        $escaped = $text.Replace("'", "''")
        if ($text -match '[\s''"]') {
            [void]$parts.Add("-$key '$escaped'")
        }
        else {
            [void]$parts.Add("-$key $escaped")
        }
    }

    return ($parts -join ' ')
}

function Get-PstTui51ValidateSetValue {
    <#
    .SYNOPSIS
        Reads ValidateSet values from a command parameter, if present.
    #>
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

function Test-PstTui51ParameterMandatory {
    <#
    .SYNOPSIS
        Returns $true when any parameter set marks the parameter as mandatory.
    #>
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

function ConvertTo-PstTui51CanonicalValidateSet {
    <#
    .SYNOPSIS
        Canonicalises a ValidateSet value using case-insensitive matching.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $false)]
        [AllowEmptyString()]
        [string]$Value,

        [Parameter(Mandatory = $true)]
        [string[]]$ValidateSet
    )

    if ([string]::IsNullOrWhiteSpace($Value)) {
        return ''
    }
    $trimmed = $Value.Trim()
    foreach ($candidate in $ValidateSet) {
        if ($candidate -eq $trimmed) {
            return $candidate
        }
    }
    foreach ($candidate in $ValidateSet) {
        if ([string]::Equals($candidate, $trimmed, [System.StringComparison]::OrdinalIgnoreCase)) {
            return $candidate
        }
    }
    return $trimmed
}

#endregion Pure helpers

#region Module discovery

function Get-PstTui51DefaultModulePath {
    [CmdletBinding()]
    [OutputType([string])]
    param ()

    $examplesRoot = $PSScriptRoot
    if ([string]::IsNullOrWhiteSpace($examplesRoot) -and -not [string]::IsNullOrWhiteSpace($PSCommandPath)) {
        $examplesRoot = Split-Path -Path $PSCommandPath -Parent
    }
    $interactiveRoot = Split-Path -Path $examplesRoot -Parent
    $repoRoot = Split-Path -Path $interactiveRoot -Parent
    $src = Join-Path -Path $repoRoot -ChildPath 'src'
    $moduleDir = Join-Path -Path $src -ChildPath 'MyPowerShellTemplates'
    return (Join-Path -Path $moduleDir -ChildPath 'MyPowerShellTemplates.psd1')
}

function Import-PstTui51Module {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $false)]
        [string]$Path
    )

    if (Get-Module -Name 'MyPowerShellTemplates') {
        return
    }

    if ([string]::IsNullOrWhiteSpace($Path)) {
        $Path = Get-PstTui51DefaultModulePath
    }
    if (-not (Test-Path -Path $Path)) {
        throw "MyPowerShellTemplates manifest not found: $Path"
    }
    Import-Module -Name $Path -Force -ErrorAction Stop | Out-Null
}

function Get-PstTui51Catalog {
    <#
    .SYNOPSIS
        Discovers public template functions through the module's Get-PstPublicFunction helper.
    #>
    [CmdletBinding()]
    [OutputType([object[]])]
    param ()

    $module = Get-Module -Name 'MyPowerShellTemplates'
    if (-not $module) {
        throw 'Import MyPowerShellTemplates before starting the TUI example.'
    }

    $catalog = & $module { @(Get-PstPublicFunction) }
    return @($catalog)
}

function Get-PstTui51ParameterMap {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param ()

    $module = Get-Module -Name 'MyPowerShellTemplates'
    if (-not $module) {
        throw 'Import MyPowerShellTemplates before starting the TUI example.'
    }
    return & $module { Get-PstTuiParameterMap }
}

function Get-PstTui51FunctionHelpText {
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

    $lines = New-Object System.Collections.ArrayList
    if ($help.Synopsis) {
        [void]$lines.Add(('Synopsis: ' + ([string]$help.Synopsis).Trim()))
    }
    if ($help.Description) {
        $description = ($help.Description | Out-String).Trim()
        if (-not [string]::IsNullOrWhiteSpace($description)) {
            [void]$lines.Add('')
            [void]$lines.Add('Description:')
            foreach ($line in ($description -split '\r?\n')) {
                [void]$lines.Add($line.TrimEnd())
            }
        }
    }
    return [string[]]@($lines)
}

function Get-PstTui51ParameterField {
    <#
    .SYNOPSIS
        Builds editable parameter fields from Get-Command metadata, reusing TUI prompt text when available.
    #>
    [CmdletBinding()]
    [OutputType([object[]])]
    param (
        [Parameter(Mandatory = $true)]
        [string]$FunctionName
    )

    $command = Get-Command -Name $FunctionName -ErrorAction Stop
    $common = Get-PstTui51CommonParameterName
    $map = Get-PstTui51ParameterMap
    $promptLookup = @{}
    if ($map.ContainsKey($FunctionName)) {
        foreach ($definition in @($map[$FunctionName])) {
            $promptLookup[$definition.Name] = $definition
        }
    }

    $fields = @()
    foreach ($parameter in @($command.Parameters.Values | Sort-Object -Property Name)) {
        if ($common -contains $parameter.Name) {
            continue
        }
        if (-not (Test-PstTui51CommandParameter -FunctionName $FunctionName -ParameterName $parameter.Name)) {
            continue
        }

        $validateSet = @(Get-PstTui51ValidateSetValue -Parameter $parameter)
        $isSwitch = ($parameter.ParameterType -eq [switch])
        $kind = 'String'
        if ($isSwitch) {
            $kind = 'Switch'
        }
        elseif ($validateSet.Count -gt 0) {
            $kind = 'ValidateSet'
        }
        elseif ($parameter.ParameterType -eq [bool]) {
            $kind = 'Switch'
        }

        $prompt = $parameter.Name
        $passSwitch = $null
        $mandatory = Test-PstTui51ParameterMandatory -Parameter $parameter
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

        $fields += [PSCustomObject]@{
            Name       = $parameter.Name
            Prompt     = $prompt
            Kind       = $kind
            Mandatory  = $mandatory
            ValidateSet = $validateSet
            PassSwitch = $passSwitch
            Value      = ''
            Checked    = $false
        }
    }

    return @($fields)
}

function ConvertTo-PstTui51BoundParameter {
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
        if (-not (Test-PstTui51CommandParameter -FunctionName $FunctionName -ParameterName $item.Name)) {
            continue
        }

        if ($item.Kind -eq 'Switch') {
            if ($item.Checked) {
                $bound[$item.Name] = $true
            }
            continue
        }

        $text = [string]$item.Value
        if ([string]::IsNullOrWhiteSpace($text)) {
            continue
        }

        if ($item.Kind -eq 'ValidateSet' -and $item.ValidateSet) {
            $text = ConvertTo-PstTui51CanonicalValidateSet -Value $text -ValidateSet @($item.ValidateSet)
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

        if ($item.PassSwitch -and (Test-PstTui51CommandParameter -FunctionName $FunctionName -ParameterName $item.PassSwitch)) {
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

function Test-PstTui51SupportsWhatIf {
    [CmdletBinding()]
    [OutputType([bool])]
    param (
        [Parameter(Mandatory = $true)]
        [string]$FunctionName
    )

    return (Test-PstTui51CommandParameter -FunctionName $FunctionName -ParameterName 'WhatIf')
}

#endregion Module discovery

#region Console rendering

$script:PstTui51State = $null

function Test-PstTui51InteractiveHost {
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

function Save-PstTui51ConsoleState {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param ()

    $saved = @{
        ForegroundColor       = [ConsoleColor]::Gray
        BackgroundColor       = [ConsoleColor]::Black
        CursorVisible         = $true
        CursorLeft            = 0
        CursorTop             = 0
        TreatControlCAsInput  = $false
        CancelRequested       = $false
        OutputEncoding        = $null
    }

    try { $saved.ForegroundColor = [Console]::ForegroundColor } catch { $saved.ForegroundColor = [ConsoleColor]::Gray }
    try { $saved.BackgroundColor = [Console]::BackgroundColor } catch { $saved.BackgroundColor = [ConsoleColor]::Black }
    try { $saved.CursorVisible = [Console]::CursorVisible } catch { $saved.CursorVisible = $true }
    try { $saved.CursorLeft = [Console]::CursorLeft } catch { $saved.CursorLeft = 0 }
    try { $saved.CursorTop = [Console]::CursorTop } catch { $saved.CursorTop = 0 }
    try { $saved.TreatControlCAsInput = [Console]::TreatControlCAsInput } catch { $saved.TreatControlCAsInput = $false }
    try { $saved.OutputEncoding = [Console]::OutputEncoding } catch { $saved.OutputEncoding = $null }
    return $saved
}

function Restore-PstTui51ConsoleState {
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
        }
    }

    try { [Console]::TreatControlCAsInput = [bool]$SavedState.TreatControlCAsInput } catch { Write-Debug 'TreatControlCAsInput restore skipped.' }
    try { [Console]::ForegroundColor = $SavedState.ForegroundColor } catch { try { [Console]::ResetColor() } catch { Write-Debug 'Foreground restore skipped.' } }
    try { [Console]::BackgroundColor = $SavedState.BackgroundColor } catch { try { [Console]::ResetColor() } catch { Write-Debug 'Background restore skipped.' } }
    try { [Console]::CursorVisible = [bool]$SavedState.CursorVisible } catch { Write-Debug 'Cursor restore skipped.' }
    if ($SavedState.ContainsKey('OutputEncoding') -and $null -ne $SavedState.OutputEncoding) {
        try { [Console]::OutputEncoding = $SavedState.OutputEncoding } catch { Write-Debug 'OutputEncoding restore skipped.' }
    }
    try {
        [Console]::ForegroundColor = $SavedState.ForegroundColor
        [Console]::BackgroundColor = $SavedState.BackgroundColor
        [Console]::Clear()
    }
    catch {
        Write-Debug 'Background clear skipped.'
    }
}

function Get-PstTui51WindowSize {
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

function Write-PstTui51At {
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
        [ConsoleColor]$ForegroundColor = [ConsoleColor]::Gray,

        [Parameter(Mandatory = $false)]
        [ConsoleColor]$BackgroundColor = [ConsoleColor]::Black
    )

    if ($null -eq $Text) { $Text = '' }
    $size = Get-PstTui51WindowSize
    if ($Top -lt 0 -or $Top -ge $size.Height) { return }
    if ($Left -lt 0) { $Left = 0 }
    if ($Left -ge ($size.Width - 1)) { return }

    $max = ($size.Width - 1) - $Left
    if ($Text.Length -gt $max) {
        $Text = $Text.Substring(0, $max)
    }

    try {
        [Console]::SetCursorPosition($Left, $Top)
        [Console]::ForegroundColor = $ForegroundColor
        [Console]::BackgroundColor = $BackgroundColor
        [Console]::Write($Text)
    }
    catch {
        Write-Debug ("Console write skipped: {0}" -f $_.Exception.Message)
    }
}

function Clear-PstTui51Screen {
    [CmdletBinding()]
    param ()

    $size = Get-PstTui51WindowSize
    $blank = ' ' * ($size.Width - 1)
    for ($row = 0; $row -lt $size.Height; $row++) {
        Write-PstTui51At -Left 0 -Top $row -Text $blank -ForegroundColor Gray -BackgroundColor Black
    }
}

function Write-PstTui51Box {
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
        [hashtable]$Box
    )

    if ($Width -lt 4 -or $Height -lt 3) { return }

    $inner = $Width - 2
    $titleText = ''
    if (-not [string]::IsNullOrWhiteSpace($Title)) {
        $titleText = ' ' + $Title + ' '
        if ($titleText.Length -gt $inner) {
            $titleText = $titleText.Substring(0, $inner)
        }
    }
    $remain = $inner - $titleText.Length
    $topLine = $Box.TopLeft + $titleText + ($Box.Horizontal * $remain) + $Box.TopRight
    Write-PstTui51At -Left $Left -Top $Top -Text $topLine -ForegroundColor Cyan -BackgroundColor DarkBlue

    for ($row = 1; $row -lt ($Height - 1); $row++) {
        $line = $Box.Vertical + (' ' * $inner) + $Box.Vertical
        Write-PstTui51At -Left $Left -Top ($Top + $row) -Text $line -ForegroundColor Cyan -BackgroundColor DarkBlue
    }

    $bottom = $Box.BottomLeft + ($Box.Horizontal * $inner) + $Box.BottomRight
    Write-PstTui51At -Left $Left -Top ($Top + $Height - 1) -Text $bottom -ForegroundColor Cyan -BackgroundColor DarkBlue
}

function Read-PstTui51Key {
    [CmdletBinding()]
    [OutputType([System.ConsoleKeyInfo])]
    param ()

    while ($true) {
        if ($script:PstTui51State -and $script:PstTui51State.CancelRequested) {
            return New-Object System.ConsoleKeyInfo ([char]27, [ConsoleKey]::Escape, $false, $false, $false)
        }
        if ([Console]::KeyAvailable) {
            return [Console]::ReadKey($true)
        }
        Start-Sleep -Milliseconds 40
    }
}

function Show-PstTui51Busy {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true)]
        [string]$Message,

        [Parameter(Mandatory = $true)]
        [int]$Percent,

        [Parameter(Mandatory = $true)]
        [int]$Tick,

        [Parameter(Mandatory = $true)]
        [hashtable]$Box
    )

    $size = Get-PstTui51WindowSize
    $width = [Math]::Min(56, $size.Width - 4)
    $left = [int](($size.Width - $width) / 2)
    $top = [int](($size.Height - 7) / 2)
    Write-PstTui51Box -Left $left -Top $top -Width $width -Height 7 -Title 'Working' -Box $Box
    $spinner = Get-PstTui51SpinnerFrame -Index $Tick
    $bar = Format-PstTui51ProgressBar -Percent $Percent -Width ($width - 12)
    Write-PstTui51At -Left ($left + 2) -Top ($top + 2) -Text (Format-PstTui51Pad -Text (" $spinner  $Message") -Width ($width - 4)) -ForegroundColor White -BackgroundColor DarkBlue
    Write-PstTui51At -Left ($left + 2) -Top ($top + 4) -Text (Format-PstTui51Pad -Text $bar -Width ($width - 4)) -ForegroundColor Yellow -BackgroundColor DarkBlue
}

#endregion Console rendering

#region Interactive application

function Get-PstTui51StatusHint {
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
        'Detail' { return 'Enter Params  H Help  Esc Back' }
        'Parameter' { return 'Up/Down Move  Space Tick  Enter Edit  Tab Next  Esc Back' }
        'Input' { return 'Type value  Enter Accept  Esc Cancel' }
        'Radio' { return 'Up/Down Choose  Enter Accept  Esc Cancel' }
        'Confirm' { return 'Left/Right Choose  Enter Accept  Esc Cancel' }
        'Preview' { return 'Enter Continue  Esc Back' }
        'Output' { return 'Any key returns to the menu' }
        default { return 'Arrows Move  Enter Select  Esc Back  Ctrl+C Quit' }
    }
}

function Show-PstTui51Frame {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true)]
        [hashtable]$App
    )

    $size = Get-PstTui51WindowSize
    $box = $App.Box
    Clear-PstTui51Screen
    Write-PstTui51Box -Left 0 -Top 0 -Width ($size.Width - 1) -Height ($size.Height - 2) -Title 'MyPowerShellTemplates  PS 5.1 TUI' -Box $box

    $header = ' ' + $App.Breadcrumb
    Write-PstTui51At -Left 2 -Top 1 -Text (Format-PstTui51Pad -Text $header -Width ($size.Width - 5)) -ForegroundColor Yellow -BackgroundColor DarkBlue

    $contentTop = 3
    $contentHeight = $size.Height - 7
    $contentWidth = $size.Width - 5

    switch ($App.Screen) {
        'Main' {
            $items = @($App.MainItems)
            for ($i = 0; $i -lt $items.Count; $i++) {
                $prefix = '  '
                $fg = [ConsoleColor]::White
                $bg = [ConsoleColor]::DarkBlue
                if ($i -eq $App.SelectedIndex) {
                    $prefix = '> '
                    $fg = [ConsoleColor]::Black
                    $bg = [ConsoleColor]::Gray
                }
                $line = Format-PstTui51Pad -Text ($prefix + $items[$i]) -Width $contentWidth
                Write-PstTui51At -Left 2 -Top ($contentTop + $i) -Text $line -ForegroundColor $fg -BackgroundColor $bg
            }
        }
        'Verb' {
            $groups = @($App.Groups)
            for ($i = 0; $i -lt $groups.Count; $i++) {
                $label = '{0}  ({1})' -f $groups[$i].Verb, @($groups[$i].Functions).Count
                $prefix = '  '
                $fg = [ConsoleColor]::White
                $bg = [ConsoleColor]::DarkBlue
                if ($i -eq $App.SelectedIndex) {
                    $prefix = '> '
                    $fg = [ConsoleColor]::Black
                    $bg = [ConsoleColor]::Gray
                }
                $line = Format-PstTui51Pad -Text ($prefix + $label) -Width $contentWidth
                Write-PstTui51At -Left 2 -Top ($contentTop + $i) -Text $line -ForegroundColor $fg -BackgroundColor $bg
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
                $prefix = '  '
                $fg = [ConsoleColor]::White
                $bg = [ConsoleColor]::DarkBlue
                if ($index -eq $App.SelectedIndex) {
                    $prefix = '> '
                    $fg = [ConsoleColor]::Black
                    $bg = [ConsoleColor]::Gray
                }
                $label = '{0,-24} {1}' -f $item.Name, $item.Synopsis
                $line = Format-PstTui51Pad -Text ($prefix + $label) -Width $contentWidth
                Write-PstTui51At -Left 2 -Top ($contentTop + $row) -Text $line -ForegroundColor $fg -BackgroundColor $bg
            }
            $synopsis = ''
            if ($functions.Count -gt 0) {
                $synopsis = [string]$functions[$App.SelectedIndex].Synopsis
            }
            Write-PstTui51At -Left 2 -Top ($contentTop + $visible + 1) -Text (Format-PstTui51Pad -Text ('Synopsis: ' + $synopsis) -Width $contentWidth) -ForegroundColor Yellow -BackgroundColor DarkBlue
        }
        'Detail' {
            $helpLines = @($App.HelpLines)
            $max = [Math]::Min($helpLines.Count, $contentHeight)
            for ($i = 0; $i -lt $max; $i++) {
                Write-PstTui51At -Left 2 -Top ($contentTop + $i) -Text (Format-PstTui51Pad -Text $helpLines[$i] -Width $contentWidth) -ForegroundColor White -BackgroundColor DarkBlue
            }
        }
        'Parameter' {
            $fields = @($App.Fields)
            $actions = @('Preview command', 'Run -WhatIf', 'Run for real', 'Back')
            $total = $fields.Count + $actions.Count
            for ($i = 0; $i -lt $total; $i++) {
                $prefix = '  '
                $fg = [ConsoleColor]::White
                $bg = [ConsoleColor]::DarkBlue
                if ($i -eq $App.SelectedIndex) {
                    $prefix = '> '
                    $fg = [ConsoleColor]::Black
                    $bg = [ConsoleColor]::Gray
                }
                if ($i -lt $fields.Count) {
                    $field = $fields[$i]
                    $mark = '[ ]'
                    $valueText = [string]$field.Value
                    if ($field.Kind -eq 'Switch') {
                        if ($field.Checked) { $mark = '[x]' } else { $mark = '[ ]' }
                        $valueText = ''
                    }
                    elseif ($field.Kind -eq 'ValidateSet') {
                        $mark = '( )'
                        if (-not [string]::IsNullOrWhiteSpace($valueText)) { $mark = '(*)' }
                    }
                    $req = ''
                    if ($field.Mandatory) { $req = '*' }
                    $label = '{0} {1}{2}  {3}' -f $mark, $field.Name, $req, $valueText
                }
                else {
                    $label = $actions[$i - $fields.Count]
                }
                $line = Format-PstTui51Pad -Text ($prefix + $label) -Width $contentWidth
                Write-PstTui51At -Left 2 -Top ($contentTop + $i) -Text $line -ForegroundColor $fg -BackgroundColor $bg
            }
        }
        'Input' {
            Write-PstTui51At -Left 2 -Top $contentTop -Text (Format-PstTui51Pad -Text $App.InputPrompt -Width $contentWidth) -ForegroundColor Yellow -BackgroundColor DarkBlue
            $shown = $App.InputBuffer + '_'
            Write-PstTui51At -Left 2 -Top ($contentTop + 2) -Text (Format-PstTui51Pad -Text $shown -Width $contentWidth) -ForegroundColor Black -BackgroundColor Gray
        }
        'Radio' {
            $choices = @($App.RadioItems)
            for ($i = 0; $i -lt $choices.Count; $i++) {
                $mark = '( )'
                if ($i -eq $App.RadioIndex) { $mark = '(*)' }
                $prefix = '  '
                $fg = [ConsoleColor]::White
                $bg = [ConsoleColor]::DarkBlue
                if ($i -eq $App.SelectedIndex) {
                    $prefix = '> '
                    $fg = [ConsoleColor]::Black
                    $bg = [ConsoleColor]::Gray
                }
                $line = Format-PstTui51Pad -Text ('{0}{1} {2}' -f $prefix, $mark, $choices[$i]) -Width $contentWidth
                Write-PstTui51At -Left 2 -Top ($contentTop + $i) -Text $line -ForegroundColor $fg -BackgroundColor $bg
            }
        }
        'Confirm' {
            Write-PstTui51At -Left 2 -Top $contentTop -Text (Format-PstTui51Pad -Text $App.ConfirmPrompt -Width $contentWidth) -ForegroundColor Yellow -BackgroundColor DarkBlue
            $choices = @('Yes', 'No')
            for ($i = 0; $i -lt $choices.Count; $i++) {
                $mark = '( )'
                if ($i -eq $App.RadioIndex) { $mark = '(*)' }
                $fg = [ConsoleColor]::White
                $bg = [ConsoleColor]::DarkBlue
                if ($i -eq $App.RadioIndex) {
                    $fg = [ConsoleColor]::Black
                    $bg = [ConsoleColor]::Gray
                }
                $line = Format-PstTui51Pad -Text ('  {0} {1}' -f $mark, $choices[$i]) -Width 20
                Write-PstTui51At -Left 2 -Top ($contentTop + 2 + $i) -Text $line -ForegroundColor $fg -BackgroundColor $bg
            }
        }
        'Preview' {
            Write-PstTui51At -Left 2 -Top $contentTop -Text (Format-PstTui51Pad -Text 'Command preview:' -Width $contentWidth) -ForegroundColor Yellow -BackgroundColor DarkBlue
            Write-PstTui51At -Left 2 -Top ($contentTop + 2) -Text (Format-PstTui51Pad -Text $App.CommandPreview -Width $contentWidth) -ForegroundColor White -BackgroundColor DarkBlue
        }
        'Output' {
            $lines = @($App.OutputLines)
            $max = [Math]::Min($lines.Count, $contentHeight)
            for ($i = 0; $i -lt $max; $i++) {
                Write-PstTui51At -Left 2 -Top ($contentTop + $i) -Text (Format-PstTui51Pad -Text $lines[$i] -Width $contentWidth) -ForegroundColor White -BackgroundColor DarkBlue
            }
        }
    }

    $status = ' ' + (Get-PstTui51StatusHint -Screen $App.Screen)
    if (-not [string]::IsNullOrWhiteSpace($App.StatusMessage)) {
        $status = ' ' + $App.StatusMessage + '  |  ' + (Get-PstTui51StatusHint -Screen $App.Screen)
    }
    Write-PstTui51At -Left 0 -Top ($size.Height - 1) -Text (Format-PstTui51Pad -Text $status -Width ($size.Width - 1)) -ForegroundColor Black -BackgroundColor Gray
}

function Read-PstTui51InputValue {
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
        Show-PstTui51Frame -App $App
        $key = Read-PstTui51Key
        if ($App.CancelRequested -or $key.Key -eq [ConsoleKey]::Escape) {
            return $null
        }
        if ($key.Key -eq [ConsoleKey]::Enter) {
            return $App.InputBuffer
        }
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

function Read-PstTui51RadioValue {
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
    $App.RadioIndex = Resolve-PstTui51RadioIndex -Index $StartIndex -Count $Items.Count
    $App.SelectedIndex = $App.RadioIndex

    while ($true) {
        Show-PstTui51Frame -App $App
        $key = Read-PstTui51Key
        if ($App.CancelRequested -or $key.Key -eq [ConsoleKey]::Escape) {
            return $null
        }
        if ($key.Key -eq [ConsoleKey]::UpArrow) {
            $App.SelectedIndex = Move-PstTui51MenuIndex -Index $App.SelectedIndex -Count $Items.Count -Delta -1
            $App.RadioIndex = $App.SelectedIndex
        }
        elseif ($key.Key -eq [ConsoleKey]::DownArrow -or $key.Key -eq [ConsoleKey]::Tab) {
            $App.SelectedIndex = Move-PstTui51MenuIndex -Index $App.SelectedIndex -Count $Items.Count -Delta 1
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

function Read-PstTui51Confirm {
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
        Show-PstTui51Frame -App $App
        $key = Read-PstTui51Key
        if ($App.CancelRequested -or $key.Key -eq [ConsoleKey]::Escape) {
            return $false
        }
        if ($key.Key -eq [ConsoleKey]::LeftArrow -or $key.Key -eq [ConsoleKey]::UpArrow) {
            $App.RadioIndex = Move-PstTui51MenuIndex -Index $App.RadioIndex -Count 2 -Delta -1
        }
        elseif ($key.Key -eq [ConsoleKey]::RightArrow -or $key.Key -eq [ConsoleKey]::DownArrow -or $key.Key -eq [ConsoleKey]::Tab) {
            $App.RadioIndex = Move-PstTui51MenuIndex -Index $App.RadioIndex -Count 2 -Delta 1
        }
        elseif ($key.Key -eq [ConsoleKey]::Enter -or $key.Key -eq [ConsoleKey]::Spacebar) {
            return ($App.RadioIndex -eq 0)
        }
    }
}

function Invoke-PstTui51BoundCommand {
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
        if (Test-PstTui51CommandParameter -FunctionName $FunctionName -ParameterName $key) {
            $safe[$key] = $BoundParameter[$key]
        }
    }
    if ($AsWhatIf -and (Test-PstTui51SupportsWhatIf -FunctionName $FunctionName)) {
        $safe['WhatIf'] = $true
    }

    $output = & $FunctionName @safe *>&1 | Out-String
    return $output
}

function Show-PstTui51Application {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $false)]
        [string]$Path
    )

    $saved = Save-PstTui51ConsoleState
    $cancelHandler = $null
    $script:PstTui51State = @{ CancelRequested = $false }

    try {
        Import-PstTui51Module -Path $Path

        try { [Console]::TreatControlCAsInput = $true } catch { Write-Debug 'TreatControlCAsInput enable skipped.' }
        try { [Console]::CursorVisible = $false } catch { Write-Debug 'Cursor hide skipped.' }
        try { [Console]::OutputEncoding = (New-Object System.Text.UTF8Encoding $false) } catch { Write-Debug 'UTF-8 output encoding switch skipped.' }
        try {
            [Console]::BackgroundColor = [ConsoleColor]::DarkBlue
            [Console]::ForegroundColor = [ConsoleColor]::White
            [Console]::Clear()
        }
        catch {
            Write-Debug 'Console colour init skipped.'
        }

        $cancelHandler = [ConsoleCancelEventHandler] {
            param($EventSender, $CancelEventArgs)
            $null = $EventSender
            $CancelEventArgs.Cancel = $true
            if ($script:PstTui51State) {
                $script:PstTui51State.CancelRequested = $true
            }
        }
        try { [Console]::add_CancelKeyPress($cancelHandler) } catch { $cancelHandler = $null }

        $box = Get-PstTui51BoxDrawingSet
        Show-PstTui51Busy -Message 'Discovering public functions' -Percent 10 -Tick 0 -Box $box
        $catalog = @(Get-PstTui51Catalog)
        Show-PstTui51Busy -Message 'Grouping by verb' -Percent 55 -Tick 1 -Box $box
        $groups = @(Get-PstTui51VerbGroup -Catalog $catalog)
        Show-PstTui51Busy -Message 'Ready' -Percent 100 -Tick 2 -Box $box
        Start-Sleep -Milliseconds 180

        $app = @{
            Box              = $box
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
        }

        $running = $true
        while ($running) {
            if ($script:PstTui51State.CancelRequested) {
                $app.CancelRequested = $true
                $running = $false
                break
            }

            Show-PstTui51Frame -App $app
            $key = Read-PstTui51Key

            if ($key.Key -eq [ConsoleKey]::C -and ($key.Modifiers -band [ConsoleModifiers]::Control)) {
                $running = $false
                break
            }

            switch ($app.Screen) {
                'Main' {
                    if ($key.Key -eq [ConsoleKey]::UpArrow) {
                        $app.SelectedIndex = Move-PstTui51MenuIndex -Index $app.SelectedIndex -Count $app.MainItems.Count -Delta -1
                    }
                    elseif ($key.Key -eq [ConsoleKey]::DownArrow -or $key.Key -eq [ConsoleKey]::Tab) {
                        $app.SelectedIndex = Move-PstTui51MenuIndex -Index $app.SelectedIndex -Count $app.MainItems.Count -Delta 1
                    }
                    elseif ($key.Key -eq [ConsoleKey]::Escape -or $key.Key -eq [ConsoleKey]::Q) {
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
                        $app.SelectedIndex = Move-PstTui51MenuIndex -Index $app.SelectedIndex -Count $count -Delta -1
                    }
                    elseif ($key.Key -eq [ConsoleKey]::DownArrow -or $key.Key -eq [ConsoleKey]::Tab) {
                        $app.SelectedIndex = Move-PstTui51MenuIndex -Index $app.SelectedIndex -Count $count -Delta 1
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
                        $app.SelectedIndex = Move-PstTui51MenuIndex -Index $app.SelectedIndex -Count $count -Delta -1
                    }
                    elseif ($key.Key -eq [ConsoleKey]::DownArrow -or $key.Key -eq [ConsoleKey]::Tab) {
                        $app.SelectedIndex = Move-PstTui51MenuIndex -Index $app.SelectedIndex -Count $count -Delta 1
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
                        Show-PstTui51Busy -Message ('Loading help for ' + $selected.Name) -Percent 40 -Tick 3 -Box $app.Box
                        $app.HelpLines = @(Get-PstTui51FunctionHelpText -FunctionName $selected.Name)
                        $app.Screen = 'Detail'
                        $app.Breadcrumb = $app.Breadcrumb + ' > ' + $selected.Name
                    }
                }
                'Detail' {
                    if ($key.Key -eq [ConsoleKey]::Escape) {
                        $app.Screen = 'Function'
                        $app.Breadcrumb = $app.Breadcrumb -replace ' > [^>]+$', ''
                    }
                    elseif ($key.Key -eq [ConsoleKey]::Enter -or $key.Key -eq [ConsoleKey]::Tab) {
                        Show-PstTui51Busy -Message 'Reading command parameters' -Percent 70 -Tick 4 -Box $app.Box
                        $app.Fields = @(Get-PstTui51ParameterField -FunctionName $app.CurrentFunction)
                        $app.Screen = 'Parameter'
                        $app.SelectedIndex = 0
                        $app.StatusMessage = ''
                    }
                }
                'Parameter' {
                    $fields = @($app.Fields)
                    $total = $fields.Count + 4
                    if ($key.Key -eq [ConsoleKey]::UpArrow) {
                        $app.SelectedIndex = Move-PstTui51MenuIndex -Index $app.SelectedIndex -Count $total -Delta -1
                    }
                    elseif ($key.Key -eq [ConsoleKey]::DownArrow -or $key.Key -eq [ConsoleKey]::Tab) {
                        $app.SelectedIndex = Move-PstTui51MenuIndex -Index $app.SelectedIndex -Count $total -Delta 1
                    }
                    elseif ($key.Key -eq [ConsoleKey]::Escape) {
                        $app.Screen = 'Detail'
                        $app.SelectedIndex = 0
                    }
                    elseif ($key.Key -eq [ConsoleKey]::Spacebar -and $app.SelectedIndex -lt $fields.Count) {
                        $field = $fields[$app.SelectedIndex]
                        if ($field.Kind -eq 'Switch') {
                            $field.Checked = -not [bool]$field.Checked
                            $app.Fields[$app.SelectedIndex] = $field
                        }
                    }
                    elseif ($key.Key -eq [ConsoleKey]::Enter) {
                        if ($app.SelectedIndex -lt $fields.Count) {
                            $field = $fields[$app.SelectedIndex]
                            if ($field.Kind -eq 'Switch') {
                                $field.Checked = -not [bool]$field.Checked
                                $app.Fields[$app.SelectedIndex] = $field
                            }
                            elseif ($field.Kind -eq 'ValidateSet') {
                                $start = 0
                                for ($i = 0; $i -lt @($field.ValidateSet).Count; $i++) {
                                    if ($field.ValidateSet[$i] -eq $field.Value) { $start = $i }
                                }
                                $choice = Read-PstTui51RadioValue -App $app -Items @($field.ValidateSet) -StartIndex $start
                                $app.Screen = 'Parameter'
                                if ($null -ne $choice) {
                                    $field.Value = $choice
                                    $app.Fields[$app.SelectedIndex] = $field
                                }
                            }
                            else {
                                $edited = Read-PstTui51InputValue -App $app -Prompt $field.Prompt -Initial ([string]$field.Value)
                                $app.Screen = 'Parameter'
                                if ($null -ne $edited) {
                                    $field.Value = $edited
                                    $app.Fields[$app.SelectedIndex] = $field
                                }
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
                                    $bound = ConvertTo-PstTui51BoundParameter -FunctionName $app.CurrentFunction -Field $fields
                                    $app.BoundParameter = $bound
                                    $preview = Format-PstTui51CommandLine -FunctionName $app.CurrentFunction -BoundParameter $bound
                                    $app.CommandPreview = $preview
                                    if ($action -eq 0) {
                                        $app.Screen = 'Preview'
                                    }
                                    elseif ($action -eq 1) {
                                        if (-not (Test-PstTui51SupportsWhatIf -FunctionName $app.CurrentFunction)) {
                                            $app.StatusMessage = 'This command does not support -WhatIf.'
                                        }
                                        else {
                                            Show-PstTui51Busy -Message 'Running -WhatIf' -Percent 80 -Tick 5 -Box $app.Box
                                            Restore-PstTui51ConsoleState -SavedState $saved
                                            try { [Console]::CursorVisible = $true } catch { Write-Debug 'Cursor show skipped.' }
                                            $result = Invoke-PstTui51BoundCommand -FunctionName $app.CurrentFunction -BoundParameter $bound -AsWhatIf
                                            $app.OutputLines = @($result -split '\r?\n')
                                            try { [Console]::CursorVisible = $false } catch { Write-Debug 'Cursor hide skipped.' }
                                            try { [Console]::TreatControlCAsInput = $true } catch { Write-Debug 'TreatControlCAsInput enable skipped.' }
                                            $app.Screen = 'Output'
                                        }
                                    }
                                    elseif ($action -eq 2) {
                                        $ok = Read-PstTui51Confirm -App $app -Prompt ('Run for real? ' + $preview)
                                        $app.Screen = 'Parameter'
                                        if ($ok) {
                                            Show-PstTui51Busy -Message ('Running ' + $app.CurrentFunction) -Percent 90 -Tick 6 -Box $app.Box
                                            Restore-PstTui51ConsoleState -SavedState $saved
                                            try { [Console]::CursorVisible = $true } catch { Write-Debug 'Cursor show skipped.' }
                                            $result = Invoke-PstTui51BoundCommand -FunctionName $app.CurrentFunction -BoundParameter $bound
                                            $app.OutputLines = @($result -split '\r?\n')
                                            try { [Console]::CursorVisible = $false } catch { Write-Debug 'Cursor hide skipped.' }
                                            try { [Console]::TreatControlCAsInput = $true } catch { Write-Debug 'TreatControlCAsInput enable skipped.' }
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
                    if ($key.Key -eq [ConsoleKey]::Escape -or $key.Key -eq [ConsoleKey]::Enter) {
                        $app.Screen = 'Parameter'
                    }
                }
                'Output' {
                    $app.Screen = 'Parameter'
                    try {
                        [Console]::BackgroundColor = [ConsoleColor]::DarkBlue
                        [Console]::Clear()
                    }
                    catch {
                        Write-Debug 'Return to TUI colours skipped.'
                    }
                }
            }
        }
    }
    catch {
        Restore-PstTui51ConsoleState -SavedState $saved
        throw
    }
    finally {
        if ($cancelHandler) {
            try { [Console]::remove_CancelKeyPress($cancelHandler) } catch { Write-Debug 'CancelKeyPress handler removal skipped.' }
        }
        Restore-PstTui51ConsoleState -SavedState $saved
        $script:PstTui51State = $null
    }
}

#endregion Interactive application

#region Entry point

$script:PstTui51IsDotSourced = ($MyInvocation.InvocationName -eq '.')
if ($script:PstTui51IsDotSourced) {
    return
}

if ($SkipInteractive -or -not (Test-PstTui51InteractiveHost)) {
    Write-Output 'Show-PstInteractiveTui51 requires an interactive console. See docs/INTERACTIVE-TUI.md.'
    return
}

Show-PstTui51Application -Path $ModulePath

#endregion Entry point
