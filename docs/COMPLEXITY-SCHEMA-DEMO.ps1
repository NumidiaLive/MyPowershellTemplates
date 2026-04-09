# Demonstration of Get-PstComplexitySchema
# This script shows how to query and use the complexity level schemas

# Import the function
$privateRoot = Join-Path (Join-Path (Join-Path $PSScriptRoot "..") "src/MyPowerShellTemplates") "Private"
. (Join-Path $privateRoot "Get-PstComplexitySchema.ps1")

Write-Host "=== PowerShell Complexity Level Schema Demonstration ===" -ForegroundColor Cyan
Write-Host ""

# 1. Get complete schema
Write-Host "1. Complete Schema Structure:" -ForegroundColor Yellow
$completeSchema = Get-PstComplexitySchema
Write-Host "   Complexity Levels: $($completeSchema.Keys -join ', ')" -ForegroundColor Green
Write-Host ""

# 2. Get Basic Function schema
Write-Host "2. Basic Function Features:" -ForegroundColor Yellow
$basicFunc = Get-PstComplexitySchema -Complexity Basic -Type Function
Write-Host "   Description: $($basicFunc.Description)" -ForegroundColor White
Write-Host "   CmdletBinding Enabled: $($basicFunc.CmdletBinding.Enabled)" -ForegroundColor $(if ($basicFunc.CmdletBinding.Enabled) { 'Green' } else { 'Gray' })
Write-Host "   Supports Pipeline: $($basicFunc.Parameters.SupportsPipeline)" -ForegroundColor $(if ($basicFunc.Parameters.SupportsPipeline) { 'Green' } else { 'Gray' })
Write-Host "   Begin/Process/End: $($basicFunc.Structure.BeginBlock)/$($basicFunc.Structure.ProcessBlock)/$($basicFunc.Structure.EndBlock)" -ForegroundColor Gray
Write-Host "   Example Count: $($basicFunc.CommentHelp.ExampleCount)" -ForegroundColor White
Write-Host ""

# 3. Get Standard Function schema
Write-Host "3. Standard Function Features:" -ForegroundColor Yellow
$standardFunc = Get-PstComplexitySchema -Complexity Standard -Type Function
Write-Host "   Description: $($standardFunc.Description)" -ForegroundColor White
Write-Host "   CmdletBinding Enabled: $($standardFunc.CmdletBinding.Enabled)" -ForegroundColor $(if ($standardFunc.CmdletBinding.Enabled) { 'Green' } else { 'Gray' })
Write-Host "   Supports Pipeline: $($standardFunc.Parameters.SupportsPipeline)" -ForegroundColor $(if ($standardFunc.Parameters.SupportsPipeline) { 'Green' } else { 'Gray' })
Write-Host "   ShouldProcess: $($standardFunc.CmdletBinding.SupportsShouldProcess)" -ForegroundColor $(if ($standardFunc.CmdletBinding.SupportsShouldProcess) { 'Green' } else { 'Gray' })
Write-Host "   Begin/Process/End: $($standardFunc.Structure.BeginBlock)/$($standardFunc.Structure.ProcessBlock)/$($standardFunc.Structure.EndBlock)" -ForegroundColor Green
Write-Host "   Example Count: $($standardFunc.CommentHelp.ExampleCount)" -ForegroundColor White
Write-Host "   Features: $($standardFunc.Features -join ', ')" -ForegroundColor Cyan
Write-Host ""

# 4. Get Advanced Function schema
Write-Host "4. Advanced Function Features:" -ForegroundColor Yellow
$advancedFunc = Get-PstComplexitySchema -Complexity Advanced -Type Function
Write-Host "   Description: $($advancedFunc.Description)" -ForegroundColor White
Write-Host "   CmdletBinding Enabled: $($advancedFunc.CmdletBinding.Enabled)" -ForegroundColor $(if ($advancedFunc.CmdletBinding.Enabled) { 'Green' } else { 'Gray' })
Write-Host "   Supports Pipeline: $($advancedFunc.Parameters.SupportsPipeline)" -ForegroundColor $(if ($advancedFunc.Parameters.SupportsPipeline) { 'Green' } else { 'Gray' })
Write-Host "   Parameter Sets: $($advancedFunc.Parameters.SupportsParameterSets)" -ForegroundColor $(if ($advancedFunc.Parameters.SupportsParameterSets) { 'Green' } else { 'Gray' })
Write-Host "   Error Record: $($advancedFunc.ErrorHandling.UseErrorRecord)" -ForegroundColor $(if ($advancedFunc.ErrorHandling.UseErrorRecord) { 'Green' } else { 'Gray' })
Write-Host "   Output Type: $($advancedFunc.Output.UseOutputType)" -ForegroundColor $(if ($advancedFunc.Output.UseOutputType) { 'Green' } else { 'Gray' })
Write-Host "   Begin/Process/End: $($advancedFunc.Structure.BeginBlock)/$($advancedFunc.Structure.ProcessBlock)/$($advancedFunc.Structure.EndBlock)" -ForegroundColor Green
Write-Host "   Example Count: $($advancedFunc.CommentHelp.ExampleCount)" -ForegroundColor White
Write-Host "   Features: $($advancedFunc.Features -join ', ')" -ForegroundColor Cyan
Write-Host ""

# 5. Compare Module complexity levels
Write-Host "5. Module Structure Comparison:" -ForegroundColor Yellow
$basicModule = Get-PstComplexitySchema -Complexity Basic -Type Module
$standardModule = Get-PstComplexitySchema -Complexity Standard -Type Module
$advancedModule = Get-PstComplexitySchema -Complexity Advanced -Type Module

Write-Host "   Basic Module:" -ForegroundColor White
Write-Host "      Files: $($basicModule.Structure.Files.Count)" -ForegroundColor Gray
Write-Host "      Directories: $($basicModule.Structure.Directories.Count)" -ForegroundColor Gray
Write-Host "      Testing: $($basicModule.Testing.IncludeTests)" -ForegroundColor Gray
Write-Host ""

Write-Host "   Standard Module:" -ForegroundColor White
Write-Host "      Files: $($standardModule.Structure.Files.Count)" -ForegroundColor Green
Write-Host "      Directories: $($standardModule.Structure.Directories -join ', ')" -ForegroundColor Green
Write-Host "      Testing: $($standardModule.Testing.IncludeTests)" -ForegroundColor Green
Write-Host "      Documentation: $($standardModule.Documentation.IncludeReadme)" -ForegroundColor Green
Write-Host ""

Write-Host "   Advanced Module:" -ForegroundColor White
Write-Host "      Files: $($advancedModule.Structure.Files.Count)" -ForegroundColor Cyan
Write-Host "      Directories: $($advancedModule.Structure.Directories -join ', ')" -ForegroundColor Cyan
Write-Host "      Testing: $($advancedModule.Testing.IncludeTests) (Coverage: $($advancedModule.Testing.CodeCoverageTarget)%)" -ForegroundColor Cyan
Write-Host "      Documentation: $($advancedModule.Documentation.IncludeReadme)" -ForegroundColor Cyan
Write-Host "      Build Automation: $($advancedModule.Build.IncludeBuildScript)" -ForegroundColor Cyan
Write-Host "      Features: $($advancedModule.Features -join ', ')" -ForegroundColor Cyan
Write-Host ""

# 6. Show progression of logging capabilities
Write-Host "6. Logging Capabilities Progression:" -ForegroundColor Yellow
$complexities = @('Basic', 'Standard', 'Advanced')
foreach ($complexity in $complexities) {
    $schema = Get-PstComplexitySchema -Complexity $complexity -Type Function
    Write-Host "   $complexity Function:" -ForegroundColor White
    Write-Host "      WriteVerbose: $($schema.Logging.WriteVerbose)" -ForegroundColor $(if ($schema.Logging.WriteVerbose) { 'Green' } else { 'Gray' })
    Write-Host "      WriteDebug: $($schema.Logging.WriteDebug)" -ForegroundColor $(if ($schema.Logging.WriteDebug) { 'Green' } else { 'Gray' })
    Write-Host "      WriteInformation: $($schema.Logging.WriteInformation)" -ForegroundColor $(if ($schema.Logging.WriteInformation) { 'Green' } else { 'Gray' })
    Write-Host "      WriteProgress: $($schema.Logging.WriteProgress)" -ForegroundColor $(if ($schema.Logging.WriteProgress) { 'Green' } else { 'Gray' })
}
Write-Host ""

# 7. Show validation attributes progression
Write-Host "7. Validation Attributes Available:" -ForegroundColor Yellow
foreach ($complexity in $complexities) {
    $schema = Get-PstComplexitySchema -Complexity $complexity -Type Function
    $color = switch ($complexity) {
        'Basic' { 'Gray' }
        'Standard' { 'Green' }
        'Advanced' { 'Cyan' }
    }
    Write-Host "   ${complexity}: $($schema.Parameters.ValidateAttributes -join ', ')" -ForegroundColor $color
}
Write-Host ""

Write-Host "=== Demonstration Complete ===" -ForegroundColor Cyan
