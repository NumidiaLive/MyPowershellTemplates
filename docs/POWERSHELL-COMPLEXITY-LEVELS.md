# PowerShell Script Complexity Levels

PowerShell development can be categorized into different types and complexity levels. This guide helps developers understand the progression from simple scripts to complex modules and provides templates for each level.

## Script Types Hierarchy

### 1. **Simple Scripts** (.ps1)
Basic automation files that execute sequentially from top to bottom.

### 2. **Functions** 
Reusable code blocks that can be called with parameters.

### 3. **Modules** (.psm1/.psd1)
Collections of functions, variables, and other resources packaged together.

### 4. **Cmdlets**
Compiled .NET classes that follow PowerShell standards (advanced topic).

---

## Complexity Levels

### **Basic Level**
*Characteristics: Linear execution, minimal structure, basic automation*

**Use Cases:**
- Quick automation tasks
- One-time scripts
- Learning PowerShell basics
- Simple administrative tasks

#### Basic Script Example:
```powershell
# Basic script - just commands in sequence
Get-Service | Where-Object Status -eq 'Running'
Get-Process | Sort-Object CPU -Descending | Select-Object -First 10
Write-Host "Script completed"
```

#### Basic Function Example:
```powershell
# Basic function - simple input/output
function Get-SystemInfo {
    $os = Get-WmiObject -Class Win32_OperatingSystem
    $computer = Get-WmiObject -Class Win32_ComputerSystem
    
    Write-Host "OS: $($os.Caption)"
    Write-Host "Computer: $($computer.Name)"
    Write-Host "Memory: $([math]::Round($computer.TotalPhysicalMemory/1GB,2)) GB"
}
```

### **Moderate Level**
*Characteristics: Some structure, basic error handling, logging, parameter validation*

**Use Cases:**
- Production scripts with basic safety
- Reusable functions for teams
- Scripts that need basic logging
- Administrative tools with parameter validation

#### Moderate Script Example:
```powershell
# Moderate script - structured with logging and error handling
param(
    [string]$LogPath = "C:\Logs\script.log"
)

try {
    Start-Transcript -Path $LogPath -Append
    
    Write-Output "Starting system maintenance at $(Get-Date)"
    
    # Main logic with basic error handling
    $services = Get-Service -ErrorAction Stop
    $runningServices = $services | Where-Object Status -eq 'Running'
    
    Write-Output "Found $($runningServices.Count) running services"
    
    Write-Output "Maintenance completed successfully"
}
catch {
    Write-Error "Script failed: $($_.Exception.Message)"
    exit 1
}
finally {
    Stop-Transcript
}
```

#### Moderate Function Example:
```powershell
# Moderate function - parameters, validation, basic help
function Get-DiskSpaceInfo {
    <#
    .SYNOPSIS
    Gets disk space information for specified computers.
    
    .PARAMETER ComputerName
    Name of the computer to check.
    
    .EXAMPLE
    Get-DiskSpaceInfo -ComputerName "Server01"
    #>
    
    param(
        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string[]]$ComputerName = $env:COMPUTERNAME,
        
        [Parameter(Mandatory = $false)]
        [switch]$IncludePercent
    )
    
    foreach ($computer in $ComputerName) {
        try {
            $disks = Get-WmiObject -Class Win32_LogicalDisk -ComputerName $computer -ErrorAction Stop
            
            foreach ($disk in $disks) {
                $result = [PSCustomObject]@{
                    Computer = $computer
                    Drive = $disk.DeviceID
                    SizeGB = [math]::Round($disk.Size/1GB, 2)
                    FreeGB = [math]::Round($disk.FreeSpace/1GB, 2)
                }
                
                if ($IncludePercent) {
                    $result | Add-Member -NotePropertyName "PercentFree" -NotePropertyValue ([math]::Round(($disk.FreeSpace/$disk.Size)*100, 2))
                }
                
                Write-Output $result
            }
        }
        catch {
            Write-Warning "Failed to get disk info from $computer`: $($_.Exception.Message)"
        }
    }
}
```

### **Complex Level**
*Characteristics: Full cmdlet structure, comprehensive error handling, pipeline support, whatif/confirm*

**Use Cases:**
- Production-ready cmdlets
- Functions that modify system state
- Enterprise-grade tools
- Functions requiring pipeline support
- Safety-critical operations

#### Complex Function Example:
```powershell
function Set-ServiceConfiguration {
    <#
    .SYNOPSIS
        Configures Windows services with advanced options and safety checks.
    
    .DESCRIPTION
        This function provides comprehensive service configuration capabilities with
        proper error handling, pipeline support, and safety mechanisms.
    
    .PARAMETER ServiceName
        Name of the service to configure.
    
    .PARAMETER StartupType
        Desired startup type for the service.
    
    .PARAMETER Status
        Desired status for the service.
    
    .EXAMPLE
        Set-ServiceConfiguration -ServiceName "Spooler" -StartupType Automatic -Status Running
        
    .EXAMPLE
        Get-Service "Print*" | Set-ServiceConfiguration -StartupType Manual -WhatIf
    
    .NOTES
        Version:        1.0
        Author:         PowerShell Developer
        Creation Date:  November 9, 2025
        Purpose/Change: Advanced service configuration with safety checks
    #>
    
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Medium')]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true)]
        [ValidateNotNullOrEmpty()]
        [Alias('Name')]
        [string[]]$ServiceName,
        
        [Parameter(Mandatory = $false)]
        [ValidateSet('Automatic', 'Manual', 'Disabled')]
        [string]$StartupType,
        
        [Parameter(Mandatory = $false)]
        [ValidateSet('Running', 'Stopped')]
        [string]$Status,
        
        [Parameter(Mandatory = $false)]
        [switch]$Force
    )
    
    begin {
        Write-Debug "Begin '$($MyInvocation.MyCommand.Name)' at '$(Get-Date)'"
        
        # Initialize counters and validation
        $processedCount = 0
        $errorCount = 0
        
        # Critical services that require Force parameter
        $criticalServices = @('Winmgmt', 'RpcSs', 'BITS', 'Themes')
        
        Write-Verbose "Starting service configuration process"
    }
    
    process {
        foreach ($service in $ServiceName) {
            try {
                Write-Debug "Processing service: $service"
                
                # Get current service
                $currentService = Get-Service -Name $service -ErrorAction Stop
                Write-Verbose "Found service '$service' with current status: $($currentService.Status)"
                
                # Safety check for critical services
                if ($service -in $criticalServices -and -not $Force) {
                    $warningMessage = "Service '$service' is critical. Use -Force to modify."
                    Write-Warning $warningMessage
                    continue
                }
                
                # Prepare changes description for ShouldProcess
                $changes = @()
                if ($StartupType) { $changes += "StartupType: $StartupType" }
                if ($Status) { $changes += "Status: $Status" }
                $changeDescription = $changes -join ", "
                
                if ($PSCmdlet.ShouldProcess("Service '$service'", "Configure: $changeDescription")) {
                    
                    # Configure startup type
                    if ($StartupType) {
                        Write-Verbose "Setting startup type to '$StartupType' for service '$service'"
                        Set-Service -Name $service -StartupType $StartupType -ErrorAction Stop
                    }
                    
                    # Configure service status
                    if ($Status) {
                        Write-Verbose "Setting status to '$Status' for service '$service'"
                        
                        switch ($Status) {
                            'Running' {
                                if ($currentService.Status -ne 'Running') {
                                    Start-Service -Name $service -ErrorAction Stop
                                    Write-Verbose "Started service '$service'"
                                }
                            }
                            'Stopped' {
                                if ($currentService.Status -ne 'Stopped') {
                                    Stop-Service -Name $service -Force:$Force -ErrorAction Stop
                                    Write-Verbose "Stopped service '$service'"
                                }
                            }
                        }
                    }
                    
                    # Output result object
                    $result = [PSCustomObject]@{
                        ServiceName = $service
                        PreviousStatus = $currentService.Status
                        PreviousStartupType = $currentService.StartType
                        NewStatus = if ($Status) { $Status } else { $currentService.Status }
                        NewStartupType = if ($StartupType) { $StartupType } else { $currentService.StartType }
                        ConfiguredAt = Get-Date
                        Success = $true
                    }
                    
                    Write-Output $result
                    $processedCount++
                }
            }
            catch [Microsoft.PowerShell.Commands.ServiceCommandException] {
                $errorRecord = [System.Management.Automation.ErrorRecord]::new(
                    [System.InvalidOperationException]::new("Service '$service' not found or access denied: $($_.Exception.Message)"),
                    'ServiceNotFound',
                    [System.Management.Automation.ErrorCategory]::ObjectNotFound,
                    $service
                )
                Write-Error $errorRecord
                $errorCount++
            }
            catch {
                $errorRecord = [System.Management.Automation.ErrorRecord]::new(
                    $_.Exception,
                    'ServiceConfigurationFailed',
                    [System.Management.Automation.ErrorCategory]::OperationStopped,
                    $service
                )
                Write-Error $errorRecord
                $errorCount++
            }
        }
    }
    
    end {
        Write-Debug "End '$($MyInvocation.MyCommand.Name)' at '$(Get-Date)'"
        Write-Verbose "Configuration complete. Processed: $processedCount, Errors: $errorCount"
        
        if ($errorCount -gt 0) {
            Write-Warning "Completed with $errorCount errors. Check error stream for details."
        }
    }
}
```

### **Module Level**
*Characteristics: Multiple related functions, manifest file, proper exports, documentation*

**Use Cases:**
- Distributable PowerShell modules
- Enterprise toolkits
- Reusable function libraries
- PowerShell Gallery packages

#### Module Structure Example:
```powershell
# MyServiceModule.psm1
# Import private functions
$privateFunctions = Get-ChildItem -Path "$PSScriptRoot\Private\*.ps1" -ErrorAction SilentlyContinue
foreach ($function in $privateFunctions) {
    . $function.FullName
}

# Import public functions
$publicFunctions = Get-ChildItem -Path "$PSScriptRoot\Public\*.ps1" -ErrorAction SilentlyContinue
foreach ($function in $publicFunctions) {
    . $function.FullName
}

# Export only public functions
Export-ModuleMember -Function $publicFunctions.BaseName

# Module initialization
Write-Verbose "MyServiceModule loaded with $($publicFunctions.Count) public functions"
```

---

## Progression Guidelines

### **From Basic to Moderate:**
1. Add parameter validation using `[Parameter()]` attributes
2. Implement basic error handling with try/catch blocks
3. Add comment-based help with `.SYNOPSIS`, `.DESCRIPTION`, `.EXAMPLE`
4. Include logging/output statements using appropriate Write-* cmdlets
5. Use proper PowerShell naming conventions (Verb-Noun)
6. Add input validation with `[ValidateSet()]`, `[ValidateNotNullOrEmpty()]`

### **From Moderate to Complex:**
1. Implement begin/process/end blocks for pipeline support
2. Add pipeline support with `ValueFromPipeline` and `ValueFromPipelineByPropertyName`
3. Include ShouldProcess support for `-WhatIf` and `-Confirm` parameters
4. Add comprehensive error handling with custom error records
5. Implement proper debugging and verbose output using `Write-Debug` and `Write-Verbose`
6. Add parameter sets for different scenarios using `[Parameter(ParameterSetName)]`
7. Include input validation and safety checks for critical operations
8. Use proper cmdlet binding with `[CmdletBinding()]`

### **From Functions to Modules:**
1. Organize related functions together in logical groups
2. Create proper folder structure (Public/Private/Resources)
3. Add module manifest (.psd1) with proper metadata
4. Implement proper exports using `Export-ModuleMember`
5. Add module-level documentation and README files
6. Include comprehensive tests using Pester
7. Add build scripts and CI/CD pipeline
8. Consider PowerShell Gallery publishing

---

## Template Integration Strategy

For the MyPowerShellTemplates module, we can implement a `-ComplexityLevel` parameter with the following values:

### Complexity Level Enum:
- **Basic**: Minimal structure, simple execution
- **Moderate**: Parameter validation, basic error handling, help documentation
- **Complex**: Full cmdlet features, pipeline support, advanced error handling
- **Default**: Uses current template (likely Complex level)

### Implementation Examples:

```powershell
# Function creation with complexity levels
New-PstFunction -FunctionName "Get-UserInfo" -ComplexityLevel Basic
New-PstFunction -FunctionName "Set-UserPermissions" -ComplexityLevel Complex

# Script creation with complexity levels  
New-PstScript -ScriptName "DailyMaintenance" -ComplexityLevel Moderate

# Module creation with complexity levels
New-PstModule -ModuleName "UserManagement" -ComplexityLevel Complex
```

### Benefits:
1. **Learning Path**: Beginners can start with Basic and progress upward
2. **Appropriate Complexity**: Match complexity to use case requirements
3. **Consistency**: Standardized patterns across all complexity levels
4. **Best Practices**: Each level incorporates appropriate PowerShell best practices
5. **Flexibility**: Developers can choose the right level for their needs

This progression allows developers to gradually increase complexity while maintaining code quality and following PowerShell best practices established in the MyPowerShellTemplates project.