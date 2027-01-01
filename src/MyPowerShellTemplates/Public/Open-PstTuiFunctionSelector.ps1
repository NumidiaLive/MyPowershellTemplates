function Open-PstTuiFunctionSelector {
    <#
    .SYNOPSIS
        Opens an interactive console TUI for selecting and running MyPowerShellTemplates functions.

    .DESCRIPTION
        Presents a numbered console menu of available template-generating functions.
        The user selects a function, is prompted for its parameters, and the function is
        executed immediately. The menu loops until the user quits.

        For New-PstFunction, New-PstScript, and New-PstModule, a Complexity value of
        Basic, Standard, or Advanced runs that command with -UseGenerator and
        -Complexity. Press Enter at the Complexity prompt to keep template mode.
        An invalid Complexity value is rejected and the prompt is shown again.
        New-PstTuiScript is listed and prompts for Name, Path, Template, and PSVersion.
        Prompts are limited to parameters those commands actually define.
        New-PstModuleManifest, Show-PstTuiShowcase, and the automation-mode helpers
        are not offered. New-PstModuleManifest defaults rewrite the module's own files.

        Runs on all platforms (Windows, Linux, macOS) without any GUI dependency.
        Cannot be used in automation/CI mode - use individual functions directly instead.

        -Inline uses an arrow-key menu in the current scrollback instead of the
        numbered Read-Host menu. Parameter prompts still use Read-Host.

    .PARAMETER Inline
        Use the inline arrow-key menu. The default numbered menu is unchanged.

    .EXAMPLE
        Open-PstTuiFunctionSelector

        Launches the interactive console TUI. Navigate with numbers, quit with Q.

    .EXAMPLE
        Open-PstTuiFunctionSelector -Inline

        Launches the selector with an inline arrow-key menu.

    .NOTES
        Version:        1.0
        Author:         numidia
        Creation Date:  2026-04-10
        Purpose/Change: Cross-platform console TUI. Complexity uses the generator.

    .LINK
        https://github.com/NumidiaLive/MyPowershellTemplates
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingWriteHost', '', Justification = 'TUI writes colour output to the interactive console; automation guard prevents non-interactive use.')]
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $false)]
        [switch]$Inline
    )

    begin {
        Write-Debug -Message "Begin '$($MyInvocation.MyCommand.Name)' at '$(Get-Date)'"

        if (script:Test-AutomationMode) {
            $PSCmdlet.ThrowTerminatingError(
                [System.Management.Automation.ErrorRecord]::new(
                    [System.InvalidOperationException]::new(
                        'Open-PstTuiFunctionSelector cannot run in automation/CI mode. Use individual functions directly.'),
                    'AutomationModeNotSupported',
                    [System.Management.Automation.ErrorCategory]::InvalidOperation,
                    $null
                )
            )
        }

        $availableFunctions = @(Get-PstPublicFunction)

        # Prompts are real parameters of each command. See Get-PstTuiParameterMap.
        $parameterMap = Get-PstTuiParameterMap
    }

    process {
        if (-not $availableFunctions) {
            Write-Warning 'No public template functions found. Ensure the module is imported correctly.'
            return
        }

        try {
            $quit = $false

            while (-not $quit) {
                $selectedFunction = $null
                if ($Inline) {
                    $labels = @()
                    foreach ($fn in $availableFunctions) {
                        $labels += ('{0}  {1}' -f $fn.Name, $fn.Synopsis)
                    }
                    $labels += 'Quit'
                    $choice = Read-PstInlineMenu -Item $labels -Title 'MyPowerShellTemplates'
                    if ($choice -lt 0 -or $choice -eq ($labels.Count - 1)) {
                        $quit = $true
                        continue
                    }
                    $selectedFunction = $availableFunctions[$choice].Name
                }
                else {
                    Clear-Host
                    Write-Host '=======================================' -ForegroundColor DarkBlue
                    Write-Host '   MyPowerShellTemplates - TUI Menu   ' -ForegroundColor Cyan
                    Write-Host '=======================================' -ForegroundColor DarkBlue
                    Write-Host ''

                    # Numbered function list
                    $index = 1
                    foreach ($fn in $availableFunctions) {
                        Write-Host ("  [{0}] {1,-30} {2}" -f $index, $fn.Name, $fn.Synopsis) -ForegroundColor White
                        $index++
                    }

                    Write-Host ''
                    Write-Host '  [Q] Quit' -ForegroundColor Gray
                    Write-Host ''

                    $selection = Read-Host 'Select a function'

                    if ($selection -eq 'Q' -or $selection -eq 'q') {
                        $quit = $true
                        continue
                    }

                    $selectionInt = 0
                    if (-not [int]::TryParse($selection, [ref]$selectionInt) -or
                        $selectionInt -lt 1 -or
                        $selectionInt -gt $availableFunctions.Count) {
                        Write-Host "  Invalid selection. Enter a number between 1 and $($availableFunctions.Count), or Q to quit." -ForegroundColor Yellow
                        Start-Sleep -Seconds 1
                        continue
                    }

                    $selectedFunction = $availableFunctions[$selectionInt - 1].Name
                }

                Write-Host ''
                Write-Host "  Selected: $selectedFunction" -ForegroundColor Cyan
                Write-Host ''

                # Collect parameters
                $params = @{}
                $paramDefs = $parameterMap[$selectedFunction]

                if ($paramDefs) {
                    $validInput = $true
                    foreach ($paramDef in $paramDefs) {
                        $value = $null
                        do {
                            $value = Read-Host "  $($paramDef.Prompt)"
                            $needsRetry = $false

                            # StrictMode: only read optional metadata when the property exists.
                            $validateSet = $null
                            if ($paramDef.PSObject.Properties.Name -contains 'ValidateSet' -and $paramDef.ValidateSet) {
                                $validateSet = @($paramDef.ValidateSet)
                            }

                            if ($validateSet -and -not [string]::IsNullOrWhiteSpace($value)) {
                                $trimmed = $value.Trim()
                                $canonical = $validateSet | Where-Object { $_ -eq $trimmed } | Select-Object -First 1
                                if (-not $canonical) {
                                    $allowedList = $validateSet -join ', '
                                    Write-Warning ("'{0}' is not a valid {1}. Enter one of: {2}. Press Enter to skip." -f $trimmed, $paramDef.Name, $allowedList)
                                    $needsRetry = $true
                                }
                                else {
                                    $value = $canonical
                                }
                            }
                        } while ($needsRetry)

                        if ($paramDef.Mandatory -and [string]::IsNullOrWhiteSpace($value)) {
                            Write-Host "  '$($paramDef.Name)' is required." -ForegroundColor Red
                            $validInput = $false
                            break
                        }
                        if (-not [string]::IsNullOrWhiteSpace($value)) {
                            $params[$paramDef.Name] = $value.Trim()
                            if ($paramDef.PSObject.Properties.Name -contains 'PassSwitch' -and $paramDef.PassSwitch) {
                                $params[[string]$paramDef.PassSwitch] = $true
                            }
                        }
                    }

                    if (-not $validInput) {
                        Write-Host ''
                        Read-Host '  Press Enter to return to menu'
                        continue
                    }
                }

                # Execute
                Write-Host ''
                Write-Host "  Executing $selectedFunction..." -ForegroundColor Green
                Write-Host ''

                try {
                    & $selectedFunction @params
                }
                catch {
                    Write-Host "  Error: $($_.Exception.Message)" -ForegroundColor Red
                }

                Write-Host ''
                $next = Read-Host '  Press Enter to return to menu, or Q to quit'
                if ($next -eq 'Q' -or $next -eq 'q') {
                    $quit = $true
                }
            }
        }
        catch {
            if ($_.Exception -and $_.Exception.Message) {
                Write-Error "An error occurred: $($_.Exception.Message)"
            }
            else {
                Write-Error 'An error occurred, but no additional information is available.'
            }
        }
    }

    end {
        Write-Debug -Message "End '$($MyInvocation.MyCommand.Name)' at '$(Get-Date)'"
    }
}
