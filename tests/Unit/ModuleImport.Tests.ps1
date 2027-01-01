Describe 'Quiet module import' -Tag 'Unit' {
    BeforeAll {
        $script:ModulePath = Join-Path (Join-Path (Join-Path $PSScriptRoot '..') '..') 'src/MyPowerShellTemplates/MyPowerShellTemplates.psd1'
        $script:ModulePath = (Resolve-Path -Path $script:ModulePath).Path
    }

    It 'Should emit nothing on the success stream when importing' {
        $output = @(Import-Module $script:ModulePath -Force)
        $output.Count | Should -Be 0
    }

    It 'Should return only the module object when -PassThru is used' {
        $imported = @(Import-Module $script:ModulePath -Force -PassThru)
        $imported.Count | Should -Be 1
        $imported[0].Name | Should -Be 'MyPowerShellTemplates'
        $imported[0].Path | Should -Match 'MyPowerShellTemplates\.ps(m|d)1$'
    }

    It 'Should keep Import-Module quiet in a child pwsh -Command process' {
        $exe = (Get-Process -Id $PID).Path
        $command = "Import-Module -Name '$($script:ModulePath)' -Force"
        $stdout = & $exe -NoProfile -Command $command
        @($stdout).Count | Should -Be 0
    }
}
