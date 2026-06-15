# SiliconVRAM

<p align="center">
  <img src="Sources/SiliconVRAM/Assets.xcassets/AppIcon.appiconset/AppIcon-512.png" width="160" alt="SiliconVRAM icon">
</p>

SiliconVRAM is a native Liquid Glass menu-bar utility for inspecting and
changing the Apple Silicon GPU wired-memory ceiling.

> [!WARNING]
> SiliconVRAM changes undocumented macOS kernel controls. Use it at your own
> risk. A selected value is a ceiling, not memory reserved immediately, and the
> setting commonly resets after a restart.

## Features

- Menu-bar-only SwiftUI interface with Liquid Glass styling.
- Detects `iogpu.wired_limit_mb` or `debug.iogpu.wired_limit`.
- Preserves at least 2 GiB of unified memory outside the configured GPU limit.
- Uses an `SMAppService` launch daemon for one-time administrator approval.
- Validates both sides of the privileged XPC connection by code signature.
- Shows the configured kernel ceiling separately from Metal's recommended
  working-set size.
- Restores macOS behavior by writing `0` to the detected control.

## Requirements

- Apple Silicon Mac
- macOS 26 or later
- Xcode 26.5 or later
- [XcodeGen](https://github.com/yonaskolb/XcodeGen)
- An Apple Development signing team for local builds

Install XcodeGen with Homebrew:

```bash
brew install xcodegen
```

## Build

No development team or signing identity is committed to the repository.

```bash
DEVELOPMENT_TEAM=YOUR_TEAM_ID ./script/build_and_run.sh
```

The script regenerates `SiliconVRAM.xcodeproj`, builds the signed app and
helper, stages `dist/SiliconVRAM.app`, and launches it.

You can also open `SiliconVRAM.xcodeproj` and select your own team in Xcode.
The app derives its XPC signing requirements from the certificate used for the
current build.

For reliable helper registration, place a signed and notarized build in
`/Applications`. On first launch, allow its background item in System Settings.
Later limit changes do not request the administrator password again.

## Test

```bash
xcodegen generate
xcodebuild \
  -project SiliconVRAM.xcodeproj \
  -scheme SiliconVRAM \
  -derivedDataPath /tmp/SiliconVRAMTests \
  DEVELOPMENT_TEAM=YOUR_TEAM_ID \
  test
```

## Release

Version `1.0.0` is the initial open-source release. Public binary releases must
be signed with a Developer ID Application certificate and notarized by Apple:

```bash
DEVELOPMENT_TEAM=YOUR_TEAM_ID \
CODE_SIGN_IDENTITY="Developer ID Application: Your Name (TEAMID)" \
NOTARY_PROFILE=SiliconVRAM \
./script/build_release.sh
```

The script creates a notarized ZIP and SHA-256 checksum under `release/`.
Development-signed builds are intentionally not presented as public release
binaries.

See [CHANGELOG.md](CHANGELOG.md), [CONTRIBUTING.md](CONTRIBUTING.md), and
[SECURITY.md](SECURITY.md) for project details.

## License

SiliconVRAM is available under the [MIT License](LICENSE).
