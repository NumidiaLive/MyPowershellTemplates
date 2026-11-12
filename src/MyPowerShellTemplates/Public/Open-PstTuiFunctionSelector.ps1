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

        Runs on all platforms (Windows, Linux, macOS) without any GUI dependency.
        Cannot be used in automation/CI mode - use individual functions directly instead.

    .EXAMPLE
        Open-PstTuiFunctionSelector

        Launches the interactive console TUI. Navigate with numbers, quit with Q.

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
    param ()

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

        # Inline parameter map - defines prompts and mandatory flags per function
        $parameterMap = @{
            'New-PstFunction'        = @(
                [PSCustomObject]@{ Name = 'Verb';        Prompt = 'Verb (e.g. Get, Set, New)';                    Mandatory = $true  }
                [PSCustomObject]@{ Name = 'Noun';        Prompt = 'Noun (e.g. UserData)';                         Mandatory = $true  }
                [PSCustomObject]@{
                    Name        = 'Complexity'
                    Prompt      = 'Complexity [Basic|Standard|Advanced] (Enter to skip; uses generator)'
                    Mandatory   = $false
                    ValidateSet = @('Basic', 'Standard', 'Advanced')
                    PassSwitch  = 'UseGenerator'
                }
                [PSCustomObject]@{ Name = 'OutputPath';  Prompt = 'OutputPath (Enter to skip)';                   Mandatory = $false }
            )
            'New-PstModule'          = @(
                [PSCustomObject]@{ Name = 'Path';        Prompt = 'Module output path (required)';               Mandatory = $true  }
                [PSCustomObject]@{ Name = 'Description'; Prompt = 'Module description (Enter to skip)';          Mandatory = $false }
                [PSCustomObject]@{
                    Name        = 'Complexity'
                    Prompt      = 'Complexity [Basic|Standard|Advanced] (Enter to skip; uses generator)'
                    Mandatory   = $false
                    ValidateSet = @('Basic', 'Standard', 'Advanced')
                    PassSwitch  = 'UseGenerator'
                }
            )
            'New-PstModuleManifest'  = @(
                [PSCustomObject]@{ Name = 'ModuleName';  Prompt = 'Module name (required)';                       Mandatory = $true  }
                [PSCustomObject]@{ Name = 'Author';      Prompt = 'Author (Enter to skip)';                       Mandatory = $false }
                [PSCustomObject]@{ Name = 'Description'; Prompt = 'Description (Enter to skip)';                  Mandatory = $false }
                [PSCustomObject]@{ Name = 'OutputPath';  Prompt = 'OutputPath (Enter to skip)';                   Mandatory = $false }
            )
            'New-PstScript'          = @(
                [PSCustomObject]@{ Name = 'Name';        Prompt = 'Script name (required)';                       Mandatory = $true  }
                [PSCustomObject]@{ Name = 'OutputPath';  Prompt = 'OutputPath (Enter to skip)';                   Mandatory = $false }
                [PSCustomObject]@{
                    Name        = 'Complexity'
                    Prompt      = 'Complexity [Basic|Standard|Advanced] (Enter to skip; uses generator)'
                    Mandatory   = $false
                    ValidateSet = @('Basic', 'Standard', 'Advanced')
                    PassSwitch  = 'UseGenerator'
                }
            )
        }
    }

    process {
        if (-not $availableFunctions) {
            Write-Warning 'No public template functions found. Ensure the module is imported correctly.'
            return
        }

        try {
            $quit = $false

            while (-not $quit) {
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
