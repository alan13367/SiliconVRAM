# Changelog

All notable changes to SiliconVRAM are documented here.

## [1.0.0] - 2026-06-15

### Added

- Native menu-bar interface built with SwiftUI and Liquid Glass.
- Detection of the active Apple Silicon GPU wired-memory control.
- Safe allocation limits that always preserve at least 2 GiB for macOS.
- Persistent privileged helper registration through `SMAppService`.
- Code-signature validation for the privileged XPC connection.
- Separate reporting for the kernel ceiling and Metal recommendation.
- Restore-to-system-default support.
- High-contrast macOS application icon.
- Unit tests for safety limits and initial-load behavior.
