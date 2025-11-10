# PowerShell Complexity Levels - Demo Examples

# This file demonstrates the new complexity levels functionality
# added to MyPowerShellTemplates module v1.1.0

## Example 1: Basic Function
# Creates a simple function with minimal structure
New-PstFunction -Verb Get -Noun BasicData -ComplexityLevel Basic

## Example 2: Moderate Function  
# Creates a function with parameter validation and error handling
New-PstFunction -Verb Set -Noun Configuration -ComplexityLevel Moderate

## Example 3: Complex Function (Default)
# Creates a full cmdlet with begin/process/end blocks and advanced features
New-PstFunction -Verb Invoke -Noun ComplexOperation -ComplexityLevel Complex
# OR (since Complex is default for functions)
New-PstFunction -Verb Invoke -Noun ComplexOperation

## Example 4: Basic Script
# Creates a simple linear script for basic automation
New-PstScript -Name SimpleBackup -ComplexityLevel Basic

## Example 5: Moderate Script (Default)
# Creates a script with parameter validation and error handling
New-PstScript -Name MaintenanceTask -ComplexityLevel Moderate
# OR (since Moderate is default for scripts)
New-PstScript -Name MaintenanceTask

## Example 6: Complex Script
# Creates an advanced script with begin/process/end blocks
New-PstScript -Name AdvancedProcessor -ComplexityLevel Complex

## Complexity Level Guidelines:

### Use Basic Level When:
# - Creating simple automation tasks
# - Learning PowerShell basics
# - Quick one-time scripts
# - Minimal error handling needed

### Use Moderate Level When:
# - Production scripts with safety requirements
# - Team-shared functions
# - Scripts that need parameter validation
# - Basic logging and error handling required

### Use Complex Level When:
# - Production-ready cmdlets
# - Functions that modify system state
# - Pipeline processing required
# - Advanced error handling needed
# - WhatIf/Confirm support required

Write-Output "PowerShell Complexity Levels Demo - Use the examples above to create templates at different complexity levels"