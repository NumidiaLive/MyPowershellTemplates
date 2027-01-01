function New-PstTuiScript {
    <#
    .SYNOPSIS
        Creates a self-contained TUI script from a Basic or Interactive template.

    .DESCRIPTION
        Scaffolds a keyboard-driven console script that does not depend on
        MyPowerShellTemplates at runtime.

        Template Basic includes a menu and progress bar.
        Template Interactive adds checkbox toggles, spinner frames, text input
        validation, and console restore.
        Template Inline draws in the current scrollback: in-place spinner and
        progress, arrow-key menus, and checkboxes, using the terminal default colours.

        PSVersion 5.1 emits #Requires -Version 5.1, ReadKey, and ConsoleColor.
        PSVersion 7 emits #Requires -Version 7.2, $PSStyle/ANSI, and the
        alternate screen buffer.

    .PARAMETER Name
        Script file name without extension.

    .PARAMETER Path
        Destination directory. Defaults to the current location.

    .PARAMETER Template
        Basic, Interactive, or Inline. Defaults to Basic.

    .PARAMETER PSVersion
        5.1 or 7. Defaults to 5.1.

    .PARAMETER Force
        Overwrite an existing file.

    .EXAMPLE
        New-PstTuiScript -Name BuildMenu -Template Basic -PSVersion 5.1
        Creates BuildMenu.ps1 for Windows PowerShell 5.1.

    .EXAMPLE
        New-PstTuiScript -Name DeployUi -Template Interactive -PSVersion 7 -Path ./scripts
        Creates a PowerShell 7 interactive TUI script.

    .EXAMPLE
        New-PstTuiScript -Name DeployInline -Template Inline -PSVersion 5.1
        Creates an inline TUI script that does not take over the screen.

    .EXAMPLE
        New-PstTuiScript -Name BuildMenu -WhatIf
        Shows what would be created without writing a file.

    .NOTES
        Version:        1.0
        Author:         numidia
        Creation Date:  2026-12-29
        Purpose/Change: TUI script scaffolding
    #>
    [CmdletBinding(SupportsShouldProcess)]
    param (
        [Parameter(Mandatory = $true, Position = 0,
            HelpMessage = 'The name for the new TUI script file.')]
        [ValidatePattern('^[A-Za-z][A-Za-z0-9\-_]*$')]
        [string]$Name,

        [Parameter(Mandatory = $false, Position = 1,
            HelpMessage = 'Destination directory for the generated script.')]
        [string]$Path = '.',

        [Parameter(Mandatory = $false)]
        [ValidateSet('Basic', 'Interactive', 'Inline')]
        [string]$Template = 'Basic',

        [Parameter(Mandatory = $false)]
        [ValidateSet('5.1', '7')]
        [string]$PSVersion = '5.1',

        [Parameter(Mandatory = $false)]
        [switch]$Force
    )

    begin {
        Write-Debug -Message "Begin '$($MyInvocation.MyCommand.Name)' at '$(Get-Date)'"
    }

    process {
        try {
            $destinationRoot = $Path
            if ([string]::IsNullOrWhiteSpace($destinationRoot)) {
                $destinationRoot = '.'
            }
            if (-not (Test-Path -Path $destinationRoot)) {
                if (-not $PSCmdlet.ShouldProcess($destinationRoot, 'Create directory')) {
                    return
                }
                New-Item -Path $destinationRoot -ItemType Directory -Force | Out-Null
            }

            $fileName = $Name
            if ($fileName -notlike '*.ps1') {
                $fileName = $fileName + '.ps1'
            }
            $newFilePath = Join-Path -Path $destinationRoot -ChildPath $fileName

            if ((Test-Path -Path $newFilePath) -and -not $Force) {
                Write-Warning "File '$newFilePath' already exists. Use -Force to overwrite."
                return
            }

            if ($PSCmdlet.ShouldProcess($newFilePath, 'Create new TUI script')) {
                $content = Get-PstTuiScriptContent -Name $Name -Template $Template -PSVersion $PSVersion
                $content | Set-Content -Path $newFilePath -Encoding UTF8
                Write-Output ("New TUI script created: {0} (Template: {1}, PSVersion: {2})" -f $newFilePath, $Template, $PSVersion)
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
