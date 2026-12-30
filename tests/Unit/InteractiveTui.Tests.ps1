BeforeAll {
    $script:RepoRoot = (Resolve-Path -Path (Join-Path (Join-Path $PSScriptRoot '..') '..')).Path
    $script:Example51 = Join-Path (Join-Path (Join-Path $script:RepoRoot 'Examples') 'InteractiveTui') 'Show-PstInteractiveTui51.ps1'
    $script:Example72 = Join-Path (Join-Path (Join-Path $script:RepoRoot 'Examples') 'InteractiveTui') 'Show-PstInteractiveTui72.ps1'
    $script:ModulePath = Join-Path (Join-Path (Join-Path $script:RepoRoot 'src') 'MyPowerShellTemplates') 'MyPowerShellTemplates.psd1'
    $script:PublicPath = Join-Path (Join-Path (Join-Path (Join-Path $script:RepoRoot 'src') 'MyPowerShellTemplates') 'Public') '.'

    function Get-InteractiveTuiParseError {
        param(
            [Parameter(Mandatory = $true)]
            [string]$Path
        )

        $tokens = $null
        $errors = $null
        [void][System.Management.Automation.Language.Parser]::ParseFile($Path, [ref]$tokens, [ref]$errors)
        return @($errors)
    }

    function Get-InteractiveTuiAst {
        param(
            [Parameter(Mandatory = $true)]
            [string]$Path
        )

        $tokens = $null
        $errors = $null
        return [System.Management.Automation.Language.Parser]::ParseFile($Path, [ref]$tokens, [ref]$errors)
    }
}

Describe 'Interactive TUI example scripts' -Tag 'Unit' {

    Context 'Files and packaging' {
        It 'Should keep both example scripts in Examples/InteractiveTui' {
            Test-Path -Path $script:Example51 | Should -BeTrue
            Test-Path -Path $script:Example72 | Should -BeTrue
        }

        It 'Should not place the examples under the module Public folder' {
            $publicHits = @(Get-ChildItem -Path $script:PublicPath -Filter '*InteractiveTui*' -ErrorAction SilentlyContinue)
            $publicHits.Count | Should -Be 0
        }

        It 'Should not export the example scripts from the module manifest' {
            $manifest = Import-PowerShellDataFile -Path $script:ModulePath
            @($manifest.FunctionsToExport) | Should -Not -Contain 'Show-PstInteractiveTui51'
            @($manifest.FunctionsToExport) | Should -Not -Contain 'Show-PstInteractiveTui72'
        }
    }

    Context 'Parser smoke tests' {
        It 'Should parse the Windows PowerShell 5.1 example without syntax errors' {
            $errors = Get-InteractiveTuiParseError -Path $script:Example51
            $errors.Count | Should -Be 0
        }

        It 'Should save, switch, and restore output encoding in both examples' {
            $source51 = Get-Content -Path $script:Example51 -Raw
            $source72 = Get-Content -Path $script:Example72 -Raw
            $source51 | Should -Match 'OutputEncoding'
            $source51 | Should -Match 'UTF8Encoding'
            $source72 | Should -Match 'OutputEncoding'
            $source72 | Should -Match 'UTF8Encoding'
        }

        It 'Should parse the PowerShell 7 example without syntax errors' -Skip:($PSVersionTable.PSVersion.Major -lt 7) {
            $errors = Get-InteractiveTuiParseError -Path $script:Example72
            $errors.Count | Should -Be 0
        }
    }

    Context 'PowerShell 5.1 syntax guard' {
        It 'Should not use PowerShell 7-only AST nodes or features' {
            $ast = Get-InteractiveTuiAst -Path $script:Example51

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

            $psStyle = @($ast.FindAll({
                        param($node)
                        $node -is [System.Management.Automation.Language.VariableExpressionAst] -and
                        $node.VariablePath.UserPath -eq 'PSStyle'
                    }, $true))
            $psStyle.Count | Should -Be 0

            $parallel = @($ast.FindAll({
                        param($node)
                        $node -is [System.Management.Automation.Language.CommandParameterAst] -and
                        $node.ParameterName -eq 'Parallel'
                    }, $true))
            $parallel.Count | Should -Be 0

            $source = Get-Content -Path $script:Example51 -Raw
            $source | Should -Not -Match '\$PSStyle'
            $source | Should -Not -Match '\?\?'
            $source | Should -Not -Match '\?\.'
        }
    }

    Context 'Non-interactive invocation' {
        It 'Should skip the 5.1 UI when -SkipInteractive is set' {
            $output = & $script:Example51 -SkipInteractive
            $output | Should -Match 'interactive console'
        }

        It 'Should skip the 7.2 UI when -SkipInteractive is set' -Skip:($PSVersionTable.PSVersion.Major -lt 7) {
            $output = & $script:Example72 -SkipInteractive
            $output | Should -Match 'interactive console'
        }
    }
}

Describe 'Show-PstInteractiveTui51 helpers' -Tag 'Unit' {
    BeforeAll {
        . $script:Example51
    }

    It 'Should wrap menu indexes in both directions' {
        Move-PstTui51MenuIndex -Index 0 -Count 3 -Delta -1 | Should -Be 2
        Move-PstTui51MenuIndex -Index 2 -Count 3 -Delta 1 | Should -Be 0
        Move-PstTui51MenuIndex -Index 1 -Count 3 -Delta 1 | Should -Be 2
        Move-PstTui51MenuIndex -Index 0 -Count 0 -Delta 1 | Should -Be 0
    }

    It 'Should clamp radio indexes' {
        Resolve-PstTui51RadioIndex -Index -4 -Count 3 | Should -Be 0
        Resolve-PstTui51RadioIndex -Index 9 -Count 3 | Should -Be 2
        Resolve-PstTui51RadioIndex -Index 1 -Count 3 | Should -Be 1
    }

    It 'Should toggle a checkbox item' {
        $result = Switch-PstTui51CheckedItem -Checked @($false, $true, $false) -Index 1
        $result[0] | Should -BeFalse
        $result[1] | Should -BeFalse
        $result[2] | Should -BeFalse
        $again = Switch-PstTui51CheckedItem -Checked $result -Index 0
        $again[0] | Should -BeTrue
    }

    It 'Should render a classic progress bar string' {
        Format-PstTui51ProgressBar -Percent 0 -Width 10 | Should -Be '[----------]   0%'
        Format-PstTui51ProgressBar -Percent 50 -Width 10 | Should -Be '[#####-----]  50%'
        Format-PstTui51ProgressBar -Percent 100 -Width 10 | Should -Be '[##########] 100%'
        Format-PstTui51ProgressBar -Percent 150 -Width 10 | Should -Be '[##########] 100%'
    }

    It 'Should return ASCII spinner frames' {
        Get-PstTui51SpinnerFrame -Index 0 | Should -Be '|'
        Get-PstTui51SpinnerFrame -Index 1 | Should -Be '/'
        Get-PstTui51SpinnerFrame -Index 4 | Should -Be '|'
    }

    It 'Should fall back to ASCII box drawing when requested' {
        $box = Get-PstTui51BoxDrawingSet -ForceAscii
        $box.TopLeft | Should -Be '+'
        $box.Horizontal | Should -Be '-'
        $box.Vertical | Should -Be '|'
    }

    It 'Should group catalog items by verb' {
        $catalog = @(
            [PSCustomObject]@{ Name = 'New-PstScript'; Synopsis = 'script' }
            [PSCustomObject]@{ Name = 'New-PstFunction'; Synopsis = 'function' }
            [PSCustomObject]@{ Name = 'Get-PstAutomationMode'; Synopsis = 'mode' }
        )
        $groups = @(Get-PstTui51VerbGroup -Catalog $catalog)
        @($groups.Verb) | Should -Be @('Get', 'New')
        @($groups | Where-Object { $_.Verb -eq 'New' }).Functions.Name | Should -Contain 'New-PstFunction'
        @($groups | Where-Object { $_.Verb -eq 'New' }).Functions.Name | Should -Contain 'New-PstScript'
    }

    It 'Should preview a command line from bound parameters' {
        $bound = @{
            Verb         = 'Get'
            Noun         = 'Demo'
            UseGenerator = $true
            Synopsis     = 'A demo function'
        }
        $preview = Format-PstTui51CommandLine -FunctionName 'New-PstFunction' -BoundParameter $bound
        $preview | Should -Match '^New-PstFunction '
        $preview | Should -Match '-Noun Demo'
        $preview | Should -Match '-UseGenerator'
        $preview | Should -Match "-Synopsis 'A demo function'"
        $preview | Should -Match '-Verb Get'
    }
}

Describe 'Show-PstInteractiveTui51 module discovery' -Tag 'Unit' {
    BeforeAll {
        Import-Module $script:ModulePath -Force
        . $script:Example51
    }

    It 'Should discover public functions through Get-PstPublicFunction exclusions' {
        $catalog = @(Get-PstTui51Catalog)
        $names = @($catalog.Name)
        $names | Should -Contain 'New-PstFunction'
        $names | Should -Contain 'New-PstScript'
        $names | Should -Contain 'New-PstModule'
        $names | Should -Not -Contain 'Open-PstTuiFunctionSelector'
        $names | Should -Not -Contain 'Get-PstAutomationMode'
        $names | Should -Not -Contain 'Set-PstAutomationMode'
        $names | Should -Not -Contain 'New-PstModuleManifest'
    }

    It 'Should only offer parameters that Get-Command defines' {
        $fields = @(Get-PstTui51ParameterField -FunctionName 'New-PstFunction')
        $fields.Count | Should -BeGreaterThan 0
        foreach ($field in $fields) {
            Test-PstTui51CommandParameter -FunctionName 'New-PstFunction' -ParameterName $field.Name | Should -BeTrue
        }
        @($fields.Name) | Should -Contain 'Verb'
        @($fields.Name) | Should -Contain 'Noun'
        @($fields.Name) | Should -Not -Contain 'WhatIf'
        @($fields.Name) | Should -Not -Contain 'Verbose'
    }

    It 'Should reuse TUI map prompts and PassSwitch metadata for Complexity' {
        $fields = @(Get-PstTui51ParameterField -FunctionName 'New-PstFunction')
        $complexity = $fields | Where-Object { $_.Name -eq 'Complexity' }
        $complexity | Should -Not -BeNullOrEmpty
        $complexity.PassSwitch | Should -Be 'UseGenerator'
        @($complexity.ValidateSet) | Should -Contain 'Standard'
    }

    It 'Should reject bound parameters that the command does not define' {
        Test-PstTui51CommandParameter -FunctionName 'New-PstFunction' -ParameterName 'NotARealParameter' | Should -BeFalse
        Test-PstTui51SupportsWhatIf -FunctionName 'New-PstFunction' | Should -BeTrue
    }
}

Describe 'Show-PstInteractiveTui72 helpers' -Tag 'Unit' {
    BeforeAll {
        if ($PSVersionTable.PSVersion.Major -ge 7) {
            . $script:Example72
        }
    }

    It 'Should wrap menu indexes' -Skip:($PSVersionTable.PSVersion.Major -lt 7) {
        Move-PstTui72MenuIndex -Index 0 -Count 4 -Delta -1 | Should -Be 3
        Move-PstTui72MenuIndex -Index 3 -Count 4 -Delta 1 | Should -Be 0
    }

    It 'Should render a smooth block progress bar' -Skip:($PSVersionTable.PSVersion.Major -lt 7) {
        $unicodeOk = $false
        try { $unicodeOk = ([Console]::OutputEncoding.CodePage -eq 65001) } catch { $unicodeOk = $false }

        $empty = Format-PstTui72ProgressBar -Percent 0 -Width 8
        $empty | Should -Match '0%'
        $half = Format-PstTui72ProgressBar -Percent 50 -Width 8
        $half | Should -Match '50%'
        $full = Format-PstTui72ProgressBar -Percent 100 -Width 8
        $full | Should -Match '100%'
        if ($unicodeOk) {
            $empty | Should -Match '░'
            $half | Should -Match '█'
            $full | Should -Match '█'
            $full | Should -Not -Match '░'
        }
        else {
            $half | Should -Match '\['
            $full | Should -Match '#'
        }
    }

    It 'Should render an ASCII progress bar when asked' -Skip:($PSVersionTable.PSVersion.Major -lt 7) {
        Format-PstTui72ProgressBar -Percent 50 -Width 10 -Ascii | Should -Be '[#####-----]  50%'
    }

    It 'Should return Unicode spinner frames' -Skip:($PSVersionTable.PSVersion.Major -lt 7) {
        $unicodeOk = $false
        try { $unicodeOk = ([Console]::OutputEncoding.CodePage -eq 65001) } catch { $unicodeOk = $false }
        if ($unicodeOk) {
            Get-PstTui72SpinnerFrame -Index 0 -Style Circle | Should -Be '◐'
            Get-PstTui72SpinnerFrame -Index 1 -Style Circle | Should -Be '◓'
            Get-PstTui72SpinnerFrame -Index 0 -Style Braille | Should -Be '⠋'
        }
        else {
            Get-PstTui72SpinnerFrame -Index 0 -Style Circle | Should -Be '.'
            Get-PstTui72SpinnerFrame -Index 0 -Style Braille | Should -Be '[=  ]'
        }
    }

    It 'Should group catalog items by verb' -Skip:($PSVersionTable.PSVersion.Major -lt 7) {
        $catalog = @(
            [PSCustomObject]@{ Name = 'New-PstModule'; Synopsis = 'module' }
            [PSCustomObject]@{ Name = 'New-PstFunction'; Synopsis = 'function' }
        )
        $groups = @(Get-PstTui72VerbGroup -Catalog $catalog)
        $groups.Count | Should -Be 1
        $groups[0].Verb | Should -Be 'New'
        @($groups[0].Functions).Count | Should -Be 2
    }
}

Describe 'Show-PstInteractiveTui72 module discovery' -Tag 'Unit' {
    BeforeAll {
        if ($PSVersionTable.PSVersion.Major -ge 7) {
            Import-Module $script:ModulePath -Force
            . $script:Example72
        }
    }

    It 'Should discover public functions through Get-PstPublicFunction exclusions' -Skip:($PSVersionTable.PSVersion.Major -lt 7) {
        $catalog = @(Get-PstTui72Catalog)
        $names = @($catalog.Name)
        $names | Should -Contain 'New-PstFunction'
        $names | Should -Not -Contain 'Open-PstTuiFunctionSelector'
        $names | Should -Not -Contain 'New-PstModuleManifest'
    }

    It 'Should only offer parameters that Get-Command defines' -Skip:($PSVersionTable.PSVersion.Major -lt 7) {
        $fields = @(Get-PstTui72ParameterField -FunctionName 'New-PstScript')
        foreach ($field in $fields) {
            Test-PstTui72CommandParameter -FunctionName 'New-PstScript' -ParameterName $field.Name | Should -BeTrue
        }
        @($fields.Name) | Should -Contain 'Name'
        @($fields.Name) | Should -Not -Contain 'Confirm'
    }
}
