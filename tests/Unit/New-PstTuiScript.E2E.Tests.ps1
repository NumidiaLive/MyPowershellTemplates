BeforeAll {
    $script:RepoRoot = (Resolve-Path -Path (Join-Path (Join-Path $PSScriptRoot '..') '..')).Path
    $script:ModulePath = Join-Path (Join-Path (Join-Path $script:RepoRoot 'src') 'MyPowerShellTemplates') 'MyPowerShellTemplates.psd1'
    $script:AnalyzerSettings = Join-Path $script:RepoRoot 'PSScriptAnalyzerSettings.psd1'
    Import-Module $script:ModulePath -Force

    function Get-GeneratedTuiParseError {
        param(
            [Parameter(Mandatory = $true)]
            [string]$Path
        )

        $tokens = $null
        $errors = $null
        [void][System.Management.Automation.Language.Parser]::ParseFile($Path, [ref]$tokens, [ref]$errors)
        return @($errors)
    }

    function Get-GeneratedTuiAst {
        param(
            [Parameter(Mandatory = $true)]
            [string]$Path
        )

        $tokens = $null
        $errors = $null
        return [System.Management.Automation.Language.Parser]::ParseFile($Path, [ref]$tokens, [ref]$errors)
    }

    function Get-GeneratedTuiHelperPrefix {
        param(
            [Parameter(Mandatory = $true)]
            [string]$Name
        )

        return ($Name -replace '[^A-Za-z0-9]', '')
    }
}

Describe 'How to scaffold a TUI script with New-PstTuiScript' -Tag 'E2E' {

    BeforeAll {
        Push-Location $TestDrive
    }

    AfterAll {
        Pop-Location
    }

    Context 'When you ask the command what it would do' {
        It 'Should create nothing when you pass -WhatIf' {
            $target = Join-Path $TestDrive 'WhatIfTui.ps1'
            New-PstTuiScript -Name 'WhatIfTui' -Path $TestDrive -Template Basic -PSVersion 5.1 -WhatIf
            Test-Path -Path $target | Should -BeFalse
        }
    }

    Context 'When you generate a <Template> TUI for PowerShell <PSVersion>' -ForEach @(
        @{ Template = 'Basic'; PSVersion = '5.1'; ScriptName = 'GuideBasic51' }
        @{ Template = 'Basic'; PSVersion = '7'; ScriptName = 'GuideBasic7' }
        @{ Template = 'Interactive'; PSVersion = '5.1'; ScriptName = 'GuideInteractive51' }
        @{ Template = 'Interactive'; PSVersion = '7'; ScriptName = 'GuideInteractive7' }
    ) {
        It 'Should write a script file into the destination folder' {
            New-PstTuiScript -Name $ScriptName -Path $TestDrive -Template $Template -PSVersion $PSVersion -Force
            $path = Join-Path $TestDrive ($ScriptName + '.ps1')
            Test-Path -Path $path | Should -BeTrue
        }

        It 'Should parse with no syntax errors' {
            New-PstTuiScript -Name $ScriptName -Path $TestDrive -Template $Template -PSVersion $PSVersion -Force
            $path = Join-Path $TestDrive ($ScriptName + '.ps1')
            $errors = Get-GeneratedTuiParseError -Path $path
            $errors.Count | Should -Be 0
        }

        It 'Should keep the PowerShell 5.1 variant free of PowerShell 7-only syntax' -Skip:($PSVersion -ne '5.1') {
            New-PstTuiScript -Name $ScriptName -Path $TestDrive -Template $Template -PSVersion $PSVersion -Force
            $path = Join-Path $TestDrive ($ScriptName + '.ps1')
            $ast = Get-GeneratedTuiAst -Path $path

            $ternaryType = 'System.Management.Automation.Language.TernaryExpressionAst' -as [type]
            $coalesceType = 'System.Management.Automation.Language.NullCoalescingExpressionAst' -as [type]
            $conditionalType = 'System.Management.Automation.Language.NullConditionalExpressionAst' -as [type]

            if ($ternaryType) {
                @($ast.FindAll({ param($node) $node -is [System.Management.Automation.Language.TernaryExpressionAst] }, $true)).Count | Should -Be 0
            }
            if ($coalesceType) {
                @($ast.FindAll({ param($node) $node -is [System.Management.Automation.Language.NullCoalescingExpressionAst] }, $true)).Count | Should -Be 0
            }
            if ($conditionalType) {
                @($ast.FindAll({ param($node) $node -is [System.Management.Automation.Language.NullConditionalExpressionAst] }, $true)).Count | Should -Be 0
            }

            $source = Get-Content -Path $path -Raw
            $source | Should -Match '#Requires -Version 5.1'
            $source | Should -Not -Match '\$PSStyle'
            $source | Should -Not -Match '\?\?'
            $source | Should -Not -Match '\?\.'
        }

        It 'Should require PowerShell 7.2 in the modern variant' -Skip:($PSVersion -ne '7') {
            New-PstTuiScript -Name $ScriptName -Path $TestDrive -Template $Template -PSVersion $PSVersion -Force
            $path = Join-Path $TestDrive ($ScriptName + '.ps1')
            $source = Get-Content -Path $path -Raw
            $source | Should -Match '#Requires -Version 7.2'
            $source | Should -Match '\$PSStyle'
        }

        It 'Should be clean against the repository PSScriptAnalyzer settings' {
            New-PstTuiScript -Name $ScriptName -Path $TestDrive -Template $Template -PSVersion $PSVersion -Force
            $path = Join-Path $TestDrive ($ScriptName + '.ps1')
            $results = @(Invoke-ScriptAnalyzer -Path $path -Settings $script:AnalyzerSettings |
                    Where-Object { $_.Severity -eq 'Error' -or $_.Severity -eq 'Warning' })
            $results.Count | Should -Be 0
        }

        It 'Should expose helper functions you can run without a live console' -Skip:($PSVersion -eq '7' -and $PSVersionTable.PSVersion.Major -lt 7) {
            New-PstTuiScript -Name $ScriptName -Path $TestDrive -Template $Template -PSVersion $PSVersion -Force
            $path = Join-Path $TestDrive ($ScriptName + '.ps1')
            . $path

            $prefix = Get-GeneratedTuiHelperPrefix -Name $ScriptName
            $move = Get-Command -Name ("Move-{0}MenuIndex" -f $prefix) -ErrorAction Stop
            $progress = Get-Command -Name ("Format-{0}ProgressBar" -f $prefix) -ErrorAction Stop
            $spinner = Get-Command -Name ("Get-{0}SpinnerFrame" -f $prefix) -ErrorAction Stop

            & $move -Index 0 -Count 3 -Delta -1 | Should -Be 2
            & $move -Index 2 -Count 3 -Delta 1 | Should -Be 0

            $zero = & $progress -Percent 0 -Width 10
            $half = & $progress -Percent 50 -Width 10
            $full = & $progress -Percent 100 -Width 10
            $zero | Should -Match '0%'
            $half | Should -Match '50%'
            $full | Should -Match '100%'

            & $spinner -Index 0 | Should -Not -BeNullOrEmpty
            & $spinner -Index 1 | Should -Not -BeNullOrEmpty

            $spinLine = Get-Command -Name ("Format-{0}SpinnerLine" -f $prefix) -ErrorAction Stop
            $formatted = & $spinLine -Index 0 -Label 'Working...'
            $formatted | Should -Match 'Working\.\.\.'
            $formatted | Should -Not -Match '[\r\n]'
        }

        It 'Should restore console colours and clear a painted background on exit' {
            New-PstTuiScript -Name $ScriptName -Path $TestDrive -Template $Template -PSVersion $PSVersion -Force
            $path = Join-Path $TestDrive ($ScriptName + '.ps1')
            $source = Get-Content -Path $path -Raw
            $source | Should -Match 'finally'
            $source | Should -Match 'ForegroundColor = \$SavedState.ForegroundColor'
            $source | Should -Match 'BackgroundColor = \$SavedState.BackgroundColor'
            $source | Should -Match 'OutputEncoding'
            $source | Should -Match 'UTF8Encoding'
            if ($PSVersion -eq '5.1') {
                $source | Should -Match '\[Console\]::Clear\(\)'
            }
            else {
                $source | Should -Match '\[\?1049l'
                $source | Should -Match '\[0m'
                $source | Should -Match '\[\?2026l'
            }
        }

        It 'Should animate the spinner in place instead of writing a new line each frame' {
            New-PstTuiScript -Name $ScriptName -Path $TestDrive -Template $Template -PSVersion $PSVersion -Force
            $path = Join-Path $TestDrive ($ScriptName + '.ps1')
            $source = Get-Content -Path $path -Raw
            $source | Should -Match 'Format-.*SpinnerLine'
            $source | Should -Match 'Write-Host \("`r"'
            $source | Should -Match '-NoNewline'
            $source | Should -Not -Match 'Write-Host \(''{0} \{1\}'' -f \$spin, \$bar\)'
            $source | Should -Not -Match '\$spin = Get-.*SpinnerFrame'
        }

        It 'Should print a clear message when the generated script is started without a console' -Skip:($PSVersion -eq '7' -and $PSVersionTable.PSVersion.Major -lt 7) {
            New-PstTuiScript -Name $ScriptName -Path $TestDrive -Template $Template -PSVersion $PSVersion -Force
            $path = Join-Path $TestDrive ($ScriptName + '.ps1')
            $output = & $path -SkipInteractive
            $output | Should -Match 'interactive console'
        }
    }

    Context 'When a script with the same name already exists' {
        It 'Should leave the original file in place unless you pass -Force' {
            $name = 'OverwriteGuide'
            $path = Join-Path $TestDrive ($name + '.ps1')
            New-PstTuiScript -Name $name -Path $TestDrive -Template Basic -PSVersion 5.1 -Force
            Set-Content -Path $path -Value '# original'
            New-PstTuiScript -Name $name -Path $TestDrive -Template Interactive -PSVersion 7
            (Get-Content -Path $path -Raw) | Should -Match 'original'
        }

        It 'Should replace the file when you pass -Force' {
            $name = 'OverwriteGuide'
            $path = Join-Path $TestDrive ($name + '.ps1')
            New-PstTuiScript -Name $name -Path $TestDrive -Template Interactive -PSVersion 5.1 -Force
            $source = Get-Content -Path $path -Raw
            $source | Should -Match 'Interactive TUI'
            $source | Should -Not -Match '^# original'
        }
    }
}

Describe 'How to scaffold a TUI function with New-PstFunction' -Tag 'E2E' {
    BeforeAll {
        Push-Location $TestDrive
    }

    AfterAll {
        Pop-Location
    }

    It 'Should write a self-contained TUI function when Template is InteractiveTui' {
        New-PstFunction -Verb Show -Noun DemoTui -Template InteractiveTui -PSVersion 5.1 -Force
        $path = Join-Path $TestDrive 'Show-DemoTui.ps1'
        Test-Path -Path $path | Should -BeTrue
        $errors = Get-GeneratedTuiParseError -Path $path
        $errors.Count | Should -Be 0
        $source = Get-Content -Path $path -Raw
        $source | Should -Match 'function Show-DemoTui'
        $source | Should -Match '#Requires -Version 5.1'
    }
}
