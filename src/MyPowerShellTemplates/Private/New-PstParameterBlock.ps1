function New-PstParameterBlock {
    <#
    .SYNOPSIS
        Generates PowerShell parameter block code.

    .DESCRIPTION
        Creates a formatted param() block with appropriate attributes,
        validation, and features based on complexity level.

    .PARAMETER Parameters
        Array of parameter hashtables (normalized format).

    .PARAMETER Complexity
        The complexity level: Basic, Standard, or Advanced.

    .EXAMPLE
        New-PstParameterBlock -Parameters @(@{Name="UserId"; Type="string"; Mandatory=$true}) -Complexity Standard
        Generates a Standard complexity parameter block.

    .NOTES
        Version:        1.0
        Author:         numidia
        Creation Date:  2025-12-01
        Purpose:        Generate parameter blocks for functions
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory = $false)]
        [AllowEmptyCollection()]
        [hashtable[]]$Parameters = @(),

        [Parameter(Mandatory = $true)]
        [ValidateSet('Basic', 'Standard', 'Advanced')]
        [string]$Complexity
    )

    begin {
        Write-Debug "Begin '$($MyInvocation.MyCommand.Name)' at '$(Get-Date)'"
    }

    process {
        try {
            if ($Parameters.Count -eq 0) {
                Write-Verbose "No parameters specified, generating empty param block"
                return "    param()"
            }

            $features = Get-PstComplexityFeatures -Complexity $Complexity -Type Function
            $sb = [System.Text.StringBuilder]::new()

            [void]$sb.AppendLine("    param(")

            for ($i = 0; $i -lt $Parameters.Count; $i++) {
                $param = $Parameters[$i]
                $isLast = ($i -eq ($Parameters.Count - 1))

                # Build Parameter attribute
                $paramAttributes = [System.Collections.ArrayList]::new()
                [void]$paramAttributes.Add("Mandatory = `$$($param.Mandatory.ToString().ToLower())")

                # Add position for Standard and Advanced
                if ($features.Parameters.SupportsPosition -and $null -ne $param.Position) {
                    [void]$paramAttributes.Add("Position = $($param.Position)")
                }

                # Add pipeline support for Standard and Advanced
                if ($features.Parameters.SupportsPipeline -and $param.Pipeline) {
                    [void]$paramAttributes.Add("ValueFromPipeline = `$true")
                    [void]$paramAttributes.Add("ValueFromPipelineByPropertyName = `$true")
                }

                # Add help message for Standard and Advanced
                if ($features.Parameters.SupportsHelpMessages -and $param.HelpMessage) {
                    [void]$paramAttributes.Add("HelpMessage = '$($param.HelpMessage)'")
                }

                # Write Parameter attribute
                [void]$sb.AppendLine("        [Parameter($($paramAttributes -join ', '))]")

                # Add validation attributes
                if ($param.Validation.Count -gt 0) {
                    foreach ($validation in $param.Validation) {
                        # Check if validation is allowed at this complexity level
                        if ($features.Parameters.ValidateAttributes -contains $validation) {
                            [void]$sb.AppendLine("        [$validation()]")
                        }
                    }
                }

                # Add type and name
                [void]$sb.Append("        [$($param.Type)]`$$($param.Name)")

                # Add default value if specified
                if ($null -ne $param.DefaultValue) {
                    if ($param.Type -eq 'string') {
                        [void]$sb.Append(" = '$($param.DefaultValue)'")
                    }
                    elseif ($param.Type -eq 'bool') {
                        [void]$sb.Append(" = `$$($param.DefaultValue)")
                    }
                    else {
                        [void]$sb.Append(" = $($param.DefaultValue)")
                    }
                }

                # Add comma if not last parameter
                if (-not $isLast) {
                    [void]$sb.AppendLine(",")
                }
                else {
                    [void]$sb.AppendLine()
                }

                # Add blank line between parameters for readability (Standard/Advanced)
                if (-not $isLast -and $Complexity -in @('Standard', 'Advanced')) {
                    [void]$sb.AppendLine()
                }
            }

            [void]$sb.Append("    )")

            Write-Verbose "Generated $Complexity parameter block with $($Parameters.Count) parameter(s)"
            return $sb.ToString()
        }
        catch {
            Write-Error "Failed to generate parameter block: $($_.Exception.Message)"
            $PSCmdlet.ThrowTerminatingError($_)
        }
    }

    end {
        Write-Debug "End '$($MyInvocation.MyCommand.Name)' at '$(Get-Date)'"
    }
}
