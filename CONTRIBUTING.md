# Contributing

Contributions are welcome. Keep changes focused, explain behavioral risks, and
include tests when changing allocation or privileged-helper behavior.

## Local setup

1. Install Xcode 26.5 or later and XcodeGen.
2. Clone the repository.
3. Generate the Xcode project with `xcodegen generate`.
4. Select your own Apple Development team in Xcode, or export
   `DEVELOPMENT_TEAM`.
5. Run `./script/build_and_run.sh`.

Never commit a development team identifier, signing certificate, provisioning
profile, notarization credential, or user-specific Xcode data.

## Testing

Run the test suite before opening a pull request:

```bash
xcodebuild \
  -project SiliconVRAM.xcodeproj \
  -scheme SiliconVRAM \
  -derivedDataPath /tmp/SiliconVRAMTests \
  DEVELOPMENT_TEAM=YOUR_TEAM_ID \
  test
```

Privileged changes must continue to enforce the 2 GiB reserve independently in
the helper, even if the app-side validation is bypassed.

## Pull requests

- Describe the user-visible change and its motivation.
- Call out changes to signing, helper registration, or kernel writes.
- Keep generated build output out of the repository.
- Update `CHANGELOG.md` for user-visible behavior.
