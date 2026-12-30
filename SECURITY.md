# Security Policy

## Supported versions

Security fixes are provided for the latest minor release of MyPowerShellTemplates.

| Version | Supported |
| --- | --- |
| Latest minor (currently 1.6.x once published; 1.5.x until then) | Yes |
| Older minor and major versions | No |

Install the current PowerShell Gallery release:

```powershell
Install-Module -Name MyPowerShellTemplates -Scope CurrentUser
Find-Module -Name MyPowerShellTemplates | Select-Object Name, Version
```

## Reporting a vulnerability

Please report vulnerabilities privately through GitHub Security Advisories:

1. Open the repository on GitHub.
2. Go to **Security**.
3. Choose **Advisories** → **Report a vulnerability**.
4. Include the affected version, impact, and reproduction steps.

Do not open a public issue for a suspected vulnerability.

If private reporting is not yet enabled, contact the repository owner
([@NumidiaLive](https://github.com/NumidiaLive)) and ask for a private advisory
to be opened. After the repository is public, enable **Private vulnerability
reporting** as described in [docs/PUBLIC-READINESS.md](docs/PUBLIC-READINESS.md).

You should receive an acknowledgement after the report is reviewed. Please give
the maintainer time to investigate and ship a fix before any public disclosure.

## Scope

This policy covers the published module under `src/MyPowerShellTemplates/` and
the release pipeline that publishes it. Sample scripts in `Examples/` are not
part of the Gallery package.
