function Show-PstTuiShowcase {
    <#
    .SYNOPSIS
        Opens an interactive gallery of TUI widgets in Terminal, Classic, or Modern style.

    .DESCRIPTION
        Demonstrates menu, sub-menu, checkbox, radio, progress, spinner, table,
        input, confirm, message, status bar, and theme widgets. Each demo can
        show a minimal copy-pasteable snippet.

        Terminal is the default and keeps the host background. Classic uses a
        solid blue retro look. Modern uses PowerShell 7 $PSStyle/ANSI when the
        host supports virtual terminal sequences, and falls back to Terminal.

        Non-interactive or redirected hosts print a short message and exit.
        Use -ListDemos to print the catalog without opening the UI.
        On start the showcase saves the console output encoding and switches
        to UTF-8 when the host allows it. Use -Ascii to force ASCII glyphs.

    .PARAMETER Style
        Terminal, Classic, Modern, or Auto. Auto selects Terminal.

    .PARAMETER Ascii
        Force ASCII boxes, progress bars, and spinner frames.

    .PARAMETER Demo
        Jump straight to one demo by name. See -ListDemos.

    .PARAMETER ListDemos
        Write demo names and descriptions as objects and return.

    .EXAMPLE
        Show-PstTuiShowcase
        Opens the interactive widget gallery.

    .EXAMPLE
        Show-PstTuiShowcase -Style Classic -Demo Progress
        Opens the progress demo in Classic style.

    .EXAMPLE
        Show-PstTuiShowcase -ListDemos
        Lists available demos without starting the UI.

    .EXAMPLE
        Show-PstTuiShowcase -Style Terminal -Demo Spinner -Ascii
        Opens the spinner demo in the Terminal theme with ASCII glyphs.

    .NOTES
        Version:        1.0
        Author:         numidia
        Creation Date:  2026-12-29
        Purpose/Change: TUI widget showcase
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingWriteHost', '', Justification = 'Interactive TUI writes colour output to the console; non-interactive hosts skip the UI.')]
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $false)]
        [ValidateSet('Terminal', 'Classic', 'Modern', 'Auto')]
        [string]$Style = 'Auto',

        [Parameter(Mandatory = $false)]
        [ValidateSet('Menu', 'SubMenu', 'Checkbox', 'Radio', 'Progress', 'Spinner', 'Table', 'Input', 'Confirm', 'Message', 'StatusBar', 'Theme')]
        [string]$Demo,

        [Parameter(Mandatory = $false)]
        [switch]$ListDemos,

        [Parameter(Mandatory = $false)]
        [switch]$Ascii
    )

    begin {
        Write-Debug -Message "Begin '$($MyInvocation.MyCommand.Name)' at '$(Get-Date)'"
    }

    process {
        try {
            if ($ListDemos) {
                Write-Output @(Get-PstTuiShowcaseCatalog)
                return
            }

            if (-not (Test-PstTuiInteractiveHost)) {
                Write-Output 'Show-PstTuiShowcase requires an interactive console. Use -ListDemos to list demos. See docs/TUI-DEVELOPMENT.md.'
                return
            }

            $useVt = $false
            $useTrueColor = $false
            if (Test-PstTuiPowerShell7) {
                $useVt = Test-PstTuiVirtualTerminal
                $useTrueColor = Test-PstTuiTrueColor
            }

            $hostFg = [ConsoleColor]::Gray
            $hostBg = [ConsoleColor]::Black
            try { $hostFg = [Console]::ForegroundColor } catch { $hostFg = [ConsoleColor]::Gray }
            try { $hostBg = [Console]::BackgroundColor } catch { $hostBg = [ConsoleColor]::Black }

            $theme = Get-PstTuiTheme -Style $Style -UseVirtualTerminal $useVt -UseTrueColor $useTrueColor -HostForeground $hostFg -HostBackground $hostBg -ForceAscii:$Ascii
            Invoke-PstTuiShowcase -Theme $theme -Demo $Demo -Ascii:$Ascii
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
