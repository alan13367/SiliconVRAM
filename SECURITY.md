# Security Policy

SiliconVRAM includes a privileged helper and modifies undocumented kernel
controls. Security reports are treated as high priority.

## Supported versions

Only the latest published release receives security updates.

## Reporting

Please use GitHub's private security advisory feature instead of opening a
public issue for vulnerabilities involving:

- privileged helper authorization or registration
- XPC caller validation
- command or argument injection
- unsafe memory-limit validation
- code signing or release integrity

Include reproduction steps, affected macOS version, and relevant logs. Do not
include passwords, signing certificates, or notarization credentials.
