#requires -version 5.1
<#
.SYNOPSIS
    PowerShell 5.1 inline TUI example using MyPowerShellTemplates.

.DESCRIPTION
    Opens the inline showcase gallery with ASCII glyphs: spinner styles, progress
    bars, task list, prompts, tables, messages, and the extra animations.
    This script is an example. It is not exported by the module.

.PARAMETER SkipInteractive
    Print a short message and return. Used by automated tests.

.PARAMETER Demo
    Run one inline demo by name. See Show-PstTuiShowcase -Mode Inline -ListDemos.

.EXAMPLE
    Import-Module ./src/MyPowerShellTemplates/MyPowerShellTemplates.psd1 -Force
    ./Examples/InlineTui/Show-PstInlineTui51.ps1

.EXAMPLE
    ./Examples/InlineTui/Show-PstInlineTui51.ps1 -Demo Progress
#>
[CmdletBinding()]
param (
    [Parameter(Mandatory = $false)]
    [switch]$SkipInteractive,

    [Parameter(Mandatory = $false)]
    [string]$Demo
)

$modulePath = Join-Path (Join-Path (Join-Path $PSScriptRoot '..') '..') 'src/MyPowerShellTemplates/MyPowerShellTemplates.psd1'
Import-Module $modulePath -Force

if ($SkipInteractive) {
    Write-Output 'Show-PstInlineTui51 requires an interactive console.'
    return
}

Write-Output 'Inline TUI example for Windows PowerShell 5.1'
if ([string]::IsNullOrWhiteSpace($Demo)) {
    Show-PstTuiShowcase -Mode Inline -Ascii
}
else {
    Show-PstTuiShowcase -Mode Inline -Demo $Demo -Ascii
}
