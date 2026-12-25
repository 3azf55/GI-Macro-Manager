# Update and Release Guide

GI Macro Manager checks the latest published full release through the GitHub Releases API.

## Release asset requirement

Each stable release must include one complete Windows runtime ZIP named:

```text
GI-Macro-Manager-vX.Y.Z-win-x64.zip
```

The ZIP must contain a built runtime package with at least:

```text
GI Macro Manager.ahk
UMM.UI.exe
ui\index.html
ui\app.js
Macros\registry.ini
```

Source archives generated automatically by GitHub are not installable runtime packages.

## Automated release workflow

The repository includes:

```text
.github\workflows\release.yml
```

Pushing a tag such as `v1.7.1` starts a Windows build, creates the required ZIP, and publishes or updates the matching GitHub Release.

Before creating the tag, make sure these versions match:

```text
GI Macro Manager.ahk                 global AppVersion := "v1.7.1"
UIHost\UMM.UI.csproj           <Version>1.7.1</Version>
UIHost\ui\build-info.json      "version": "v1.7.1", "buildDate": null
```

Then run:

```powershell
git add .
git commit -m "Release v1.7.1"
git push

git tag v1.7.1
git push origin v1.7.1
```

The workflow runs the same source validator used by pull requests, then validates the tag against the engine and UI versions before building. The source `build-info.json` is a version template; the build script writes the actual date only into `dist`.

## Update installation behavior

The updater:

1. Requests the latest stable published release.
2. Compares its tag with the installed UI assembly version.
3. Selects the matching Windows ZIP asset.
4. Downloads the file over HTTPS.
5. Verifies the GitHub SHA-256 digest when the API provides one.
6. Extracts the ZIP with path traversal and size limits.
7. Validates that the package is a complete runtime build.
8. Merges the release catalog with the installed catalog.
9. Builds and validates a complete candidate beside the live installation.
10. Stops Macro Manager and activates the candidate with a same-volume directory swap.
11. If Windows blocks the root-directory rename because another process has the folder open, activates the same validated candidate in place while keeping a complete rollback copy.
12. Restores the original installation automatically if activation fails, then restarts the engine.

The catalog merge keeps custom macro sections and preserves the existing `Order` value for macros included in both catalogs.

The update script also keeps `settings.ini`, the `bridge` directory, and extra custom macro folders that are not present in the release package. Files are replaced only after the UI and engine stop. Source-tree builds are not treated as packaged installations and cannot self-update over project files.

The release workflow sends the Discord notification from the same workflow job chain after publishing. This avoids GitHub's rule that prevents a release created by `GITHUB_TOKEN` from triggering a separate `release` workflow.

## Manual workflow run

The release workflow can also be started from the Actions tab. Provide an existing tag in `vMAJOR.MINOR.PATCH` format. The workflow checks out that tag and refuses to publish when any project version differs.

Each release includes the runtime ZIP and a SHA-256 checksum file.
