# Basic PowerShell Script
# Simple automation script with minimal structure

# Simple variables
$Parameter = "default value"
$Parameter2 = $true

# Main script logic
Write-Output "Script starting at $(Get-Date)"
Write-Output "Parameter is: $Parameter"
Write-Output "Parameter2 is: $Parameter2"

# Basic processing
if ($Parameter2) {
    Write-Output "Condition is true, proceeding with operation"
    # Add your main logic here
} else {
    Write-Output "Condition is false, skipping operation"
}

# Simple completion message
Write-Output "Script completed at $(Get-Date)"
