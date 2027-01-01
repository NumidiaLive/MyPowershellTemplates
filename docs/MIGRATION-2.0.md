# Migrating to 2.0.0

MyPowerShellTemplates 2.0.0 is the first public release after 1.6.0. Most commands stay compatible. The breaks below need a caller change.

Related reading:

- [COMPATIBILITY.md](COMPATIBILITY.md) — 2.x pin for the UI API
- [COMMAND-REFERENCE.md](COMMAND-REFERENCE.md) — current parameters
- [CHANGELOG.md](../CHANGELOG.md) — full 2.0.0 notes

## Removed alias

`Open-PstGuiFunctionSelector` is no longer exported. Call the console selector directly.

Before:

```powershell
Open-PstGuiFunctionSelector
```

After:

```powershell
Open-PstTuiFunctionSelector
Open-PstTuiFunctionSelector -Inline
```

## Sample file names

Template mode no longer looks for `Function.ps1` or `Script.ps1`. Those files were renamed when complexity levels landed:

| Old sample | Current sample | Used by |
| --- | --- | --- |
| `Function.ps1` | `Function-Complex.ps1` | `New-PstFunction` default (`-ComplexityLevel Complex`) |
| `Script.ps1` | `Script-Moderate.ps1` | `New-PstScript` default (`-ComplexityLevel Moderate`) |

`New-PstFunction` and `New-PstScript` already select the new names. Update any script that copies the old sample paths.

Before:

```powershell
Copy-Item ./Resources/Samples/Function.ps1 ./Get-UserData.ps1
Copy-Item ./Resources/Samples/Script.ps1 ./DailyMaintenance.ps1
```

After:

```powershell
New-PstFunction -Verb Get -Noun UserData -ComplexityLevel Complex
New-PstScript -Name DailyMaintenance -ComplexityLevel Moderate
New-PstFunction -Verb Get -Noun UserData -ComplexityLevel Basic
New-PstScript -Name DataProcessor -ComplexityLevel Complex
```

## UI API pin

Pin 2.0.0 and stay on 2.x:

```powershell
RequiredModules = @(
    @{
        ModuleName     = 'MyPowerShellTemplates'
        ModuleVersion  = '2.0.0'
        MaximumVersion = '2.99.99'
    }
)
```

Importing the module still writes nothing to the success stream. Redirected and CI sessions still avoid `ReadKey` and ANSI.

## What did not break

- `New-PstFunction` still defaults to the Complex template
- `New-PstScript` still defaults to the Moderate template
- `-UseGenerator -Complexity Basic|Standard|Advanced` is unchanged
- TUI templates `-Template Tui|InteractiveTui|InlineTui` and `-PSVersion` are unchanged
- Existing public command names other than the removed alias stay exported
