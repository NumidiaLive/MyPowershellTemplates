function Get-PstTuiParameterMap {
    <#
    .SYNOPSIS
        Returns the TUI prompts for each template command.

    .DESCRIPTION
        Each entry name is a real parameter of that command. Complexity, when
        supplied, also passes -UseGenerator. New-PstModuleManifest is omitted
        because its defaults rewrite the module's own root files.

    .OUTPUTS
        Hashtable
    #>
    [CmdletBinding()]
    [OutputType([hashtable])]
    param ()

    $complexity = [PSCustomObject]@{
        Name        = 'Complexity'
        Prompt      = 'Complexity [Basic|Standard|Advanced] (Enter to skip; uses generator)'
        Mandatory   = $false
        ValidateSet = @('Basic', 'Standard', 'Advanced')
        PassSwitch  = 'UseGenerator'
    }

    return @{
        'New-PstFunction' = @(
            [PSCustomObject]@{ Name = 'Verb'; Prompt = 'Verb (e.g. Get, Set, New)'; Mandatory = $true }
            [PSCustomObject]@{ Name = 'Noun'; Prompt = 'Noun (e.g. UserData)'; Mandatory = $true }
            $complexity
            [PSCustomObject]@{ Name = 'Synopsis'; Prompt = 'Synopsis (Enter to skip)'; Mandatory = $false }
        )
        'New-PstScript' = @(
            [PSCustomObject]@{ Name = 'Name'; Prompt = 'Script name (required)'; Mandatory = $true }
            $complexity
            [PSCustomObject]@{ Name = 'Synopsis'; Prompt = 'Synopsis (Enter to skip)'; Mandatory = $false }
        )
        'New-PstModule' = @(
            [PSCustomObject]@{ Name = 'Path'; Prompt = 'Module output path (required)'; Mandatory = $true }
            $complexity
        )
    }
}
