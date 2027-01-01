# Display-mode detection and resolution for the public UI API.
# Compatible with Windows PowerShell 5.1 and PowerShell 7.

function Test-PstUiCommandLineSwitch {
    [CmdletBinding()]
    [OutputType([bool])]
    param (
        [Parameter(Mandatory = $true)]
        [string[]]$Name
    )

    try {
        $commandLine = [Environment]::GetCommandLineArgs()
        foreach ($argument in @($commandLine)) {
            foreach ($switchName in @($Name)) {
                if ([string]::Equals($argument, $switchName, [System.StringComparison]::OrdinalIgnoreCase)) {
                    return $true
                }
            }
        }
    }
    catch {
        return $false
    }
    return $false
}

function Test-PstUiInteractiveHost {
    <#
    .SYNOPSIS
        Returns true only when a public UI helper may safely read keys or draw.
    #>
    [CmdletBinding()]
    [OutputType([bool])]
    param ()

    if ($env:CI -eq 'true' -or $env:GITHUB_ACTIONS -eq 'true') {
        return $false
    }
    if ($Global:PstAutomationMode -eq $true) {
        return $false
    }
    if (-not [Environment]::UserInteractive) {
        return $false
    }
    if (Test-PstUiCommandLineSwitch -Name @('-NonInteractive', '-Command', '-c', '-EncodedCommand', '-e')) {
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
    if ($Host -and $Host.Name -eq 'ServerRemoteHost') {
        return $false
    }
    return $true
}

function Get-PstUiCapabilityCore {
    [CmdletBinding()]
    [OutputType([PSCustomObject])]
    param ()

    $interactive = Test-PstUiInteractiveHost
    $redirected = $false
    try {
        $redirected = [Console]::IsInputRedirected -or [Console]::IsOutputRedirected
    }
    catch {
        $redirected = $true
    }

    $vt = $false
    try { $vt = Test-PstTuiVirtualTerminal } catch { $vt = $false }

    $width = 0
    $height = 0
    try { $width = [Console]::WindowWidth } catch { $width = 0 }
    try { $height = [Console]::WindowHeight } catch { $height = 0 }

    $supportsCli = $true
    $supportsInline = $interactive
    $supportsFullscreen = $interactive -and ($width -le 0 -or $width -ge 40) -and ($height -le 0 -or $height -ge 12)

    $recommended = 'Cli'
    if ($supportsInline) {
        $recommended = 'Inline'
    }

    $reason = 'Host is interactive; inline drawing is the default consumer mode.'
    if (-not $interactive) {
        $reason = 'Host is not interactive; CLI plain-text mode is required.'
    }

    return [PSCustomObject]@{
        Interactive          = $interactive
        Redirected           = $redirected
        VirtualTerminal      = $vt
        WindowWidth          = $width
        WindowHeight         = $height
        SupportsCli          = $supportsCli
        SupportsInline       = $supportsInline
        SupportsFullscreen   = $supportsFullscreen
        RecommendedMode      = $recommended
        Reason               = $reason
    }
}

function Resolve-PstUiDisplayMode {
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $false)]
        [ValidateSet('Auto', 'Cli', 'Inline', 'Fullscreen')]
        [string]$DisplayMode = 'Auto',

        [Parameter(Mandatory = $false)]
        [switch]$NonInteractive
    )

    $capability = Get-PstUiCapabilityCore
    $requested = $DisplayMode
    if ($requested -eq 'Auto') {
        $requested = [string]$capability.RecommendedMode
    }

    if ($NonInteractive -or -not $capability.Interactive) {
        return 'Cli'
    }
    if ($requested -eq 'Fullscreen' -and -not $capability.SupportsFullscreen) {
        if ($capability.SupportsInline) {
            return 'Inline'
        }
        return 'Cli'
    }
    if ($requested -eq 'Inline' -and -not $capability.SupportsInline) {
        return 'Cli'
    }
    return $requested
}

function Test-PstUiTextHasAnsi {
    [CmdletBinding()]
    [OutputType([bool])]
    param (
        [Parameter(Mandatory = $false)]
        [AllowNull()]
        [AllowEmptyString()]
        [string]$Text
    )

    if ([string]::IsNullOrEmpty($Text)) {
        return $false
    }
    return ($Text.IndexOf([char]27) -ge 0)
}
