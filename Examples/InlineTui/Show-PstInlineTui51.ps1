#requires -version 5.1
<#
.SYNOPSIS
    PowerShell 5.1 inline TUI example using MyPowerShellTemplates.

.DESCRIPTION
    Demonstrates single-line spinner and progress, plus arrow-key menu, checkbox,
    and confirm widgets that stay in the current scrollback. This script is an
    example. It is not exported by the module.

.PARAMETER SkipInteractive
    Print a short message and return. Used by automated tests.

.EXAMPLE
    Import-Module ./src/MyPowerShellTemplates/MyPowerShellTemplates.psd1 -Force
    ./Examples/InlineTui/Show-PstInlineTui51.ps1
#>
[CmdletBinding()]
param (
    [Parameter(Mandatory = $false)]
    [switch]$SkipInteractive
)

$modulePath = Join-Path (Join-Path (Join-Path $PSScriptRoot '..') '..') 'src/MyPowerShellTemplates/MyPowerShellTemplates.psd1'
Import-Module $modulePath -Force

if ($SkipInteractive) {
    Write-Output 'Show-PstInlineTui51 requires an interactive console.'
    return
}

Write-Output 'Inline TUI example for Windows PowerShell 5.1'
Write-PstInlineSpinner -Label 'Preparing example' -DurationMilliseconds 640 -Ascii
0..5 | ForEach-Object { Write-PstInlineProgress -Percent ($_ * 20) -Label 'Loading' -Ascii }

$choice = Read-PstInlineMenu -Item @('Run tests', 'Open docs', 'Quit') -Title 'Inline menu'
if ($choice -lt 0 -or $choice -eq 2) {
    return
}

$flags = Read-PstInlineCheckbox -Item @('Public', 'Tests', 'Docs') -Checked @($true, $true, $false) -Title 'Include'
$ok = Read-PstInlineConfirm -Prompt 'Continue with the selected items?'
Write-Output ('Menu index: {0}; Confirm: {1}; Flags: {2}' -f $choice, $ok, ($flags -join ','))
