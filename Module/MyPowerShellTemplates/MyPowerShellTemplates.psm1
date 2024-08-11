#requires -version 5
<#
.SYNOPSIS
    <Overview of script>

.DESCRIPTION
    <Brief description of script>

.INPUTS
    <Inputs if any, otherwise state None>

.OUTPUTS
    Logs output by default to $env:temp, the users temp folder
    <Outputs if any, otherwise state None>
    <example: Log file stored in C:\Windows\Temp\<name>.log>

.NOTES
    Version:        1.0
    Author:         <Name>
    Creation Date:  <Date>
    Purpose/Change: Initial script development
  
.EXAMPLE
    <Example goes here. Repeat this attribute for more than one example>

.LINK
    Any Links with addtional information on the use of the script
#>

#region Initialisations
Set-StrictMode -Version Latest
#endregion Initialisations

#region Modules
## Import-Module ActiveDirectory
#endregion Modules

#region Declarations
[version]$Script:sModuleVersion = "1.0.0.0"
#endregion Declarations

#region Execution
try {
    Write-Debug -Message "'$($MyInvocation.MyCommand.Name)' module import starting at '$(Get-Date)', version '$($Script:sModuleVersion)'"
    
    # get Public Functions and Export them if they exist
    $PublicPath = Join-Path -Path $PSScriptRoot -ChildPath Public
    $PublicPathPs1FilesExist = Test-Path "$($PublicPath)\*.ps1"

    if ($PublicPathPs1FilesExist) {
        Write-Information "'$($PublicPath)' contains .ps1 files, dot sourcing files"
        Get-ChildItem -Path "$($PublicPath)\*.ps1" | ForEach-Object { . $_.FullName }
        Export-ModuleMember -Function (Get-ChildItem -Path "$($PublicPath)\*.ps1").BaseName
    } else {
        Write-Warning "'$($PublicPath)' does not contain any .ps1 files."
    }

    # get Private Functions 
    $PrivatePath = Join-Path -Path $PSScriptRoot -ChildPath Private
    $PrivatePathPs1FilesExist = Test-Path "$($PrivatePath)\*.ps1"

    if ($PrivatePathPs1FilesExist) {
        Write-Information "'$($PrivatePath)' contains .ps1 files, dot sourcing files"
        Get-ChildItem -Path "$($PrivatePath)\*.ps1" | ForEach-Object { . $_.FullName }
    } else {
        Write-Warning "'$($PrivatePath)' does not contain any .ps1 files."
    }

    # get Resources and create FileHashTables varuables
    $Resources = Get-ChildItem -Path (Join-Path -Path $PSScriptRoot -ChildPath Resources) -Directory
    foreach ($Resource in $Resources) {
        Set-Variable -Name $Resource.Name -Value $(Get-FileHashtable -Path $Resource.FullName)
    }

    Write-Output "'$($MyInvocation.MyCommand.Name)' imported successfuly at '$(Get-Date)'"
} catch {
    if ($_.Exception -and $_.Exception.Message) {
        Write-Error "An error occurred: $($_.Exception.Message)"
    } else {
        Write-Error "An error occurred, but no additional information is available."
    }
} finally {
    Write-Debug -Message "Finally $($MyInvocation.MyCommand.Name) at '$(Get-Date)'"
}
#endregion Execution