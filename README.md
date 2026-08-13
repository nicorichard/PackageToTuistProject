# PackageToTuistProject

Generate Tuist `Project.swift` files from your existing Swift packages.

## The Problem

You have a monorepo with an app that depends on local Swift packages:

```mermaid
graph TD
    App --> FeatureA
    App --> FeatureB
    App --> Core
    FeatureA --> Core
    FeatureB --> Core
```

Migrating to [Tuist](https://tuist.dev) means hand-writing a `Project.swift` for each package and keeping it in sync. PackageToTuistProject walks every `Package.swift` under a root directory, resolves the full dependency graph, and writes the `Project.swift` files for you.

## Who is this for?

Teams with an SPM-native modular monorepo who want to **evaluate** Tuist on a realistic project, or **adopt** it while keeping `Package.swift` as the source of truth. Either way, you stay SPM-native day-to-day and let Tuist consume the generated output — no parallel manifest to maintain.

## Install

Releases publish a macOS arm64 binary, which [mise](https://mise.jdx.dev) installs from GitHub:

```toml
[tools]
"github:nicorichard/PackageToTuistProject" = "0.1.0"
```

Prerelease versions (`0.2.0-beta.1`) are built from unmerged branches and are excluded from `latest` — pin one explicitly to install it.

## Quick Start

```bash
swift build
PackageToTuistProject ./Packages
```

Every package under `./Packages` gets a generated `Project.swift`.

## Options

| Option | Description | Default |
|--------|-------------|---------|
| `--platform` | Filter to specific platforms (repeatable). Values: `ios`, `macos`, `tvos`, `watchos`, `visionos` | all |
| `--bundle-id-prefix` | Bundle ID prefix for generated targets | `com.example` |
| `--product-type` | Product type: `staticFramework`, `framework`, `staticLibrary` | `staticFramework` |
| `--tuist-dir` | Path to Tuist directory for dependency validation | auto-detected |
| `--dry-run` | Preview changes without writing files | `false` |
| `--verbose`, `-v` | Enable verbose output | `false` |
| `--force` | Regenerate all files, ignoring timestamps | `false` |
| `--strict-deps` | Fail with a non-zero exit code if dependency validation finds issues | `false` |
| `--buildable-folders` | Emit Tuist `buildableFolders` instead of `sources`/`resources` globs. Requires Tuist ≥ [4.195.3](https://github.com/tuist/tuist/releases/tag/4.195.3). | `false` |
| `--xcconfig` | xcconfig applied to every generated project's Debug and Release configurations | none |
| `KEY=VALUE` | Build settings applied to every generated project, as trailing arguments | none |

## Buildable Folders

`--buildable-folders` emits Tuist `buildableFolders` instead of `sources`/`resources` globs — the same membership model Xcode and SwiftPM already use, so adding or removing files doesn't require regeneration and the output stays closer to the `Package.swift` it came from. Opt-in today; expected to become the default in 1.0.

## Shared Build Settings

Two ways to apply settings such as `EXCLUDED_ARCHS[sdk=iphonesimulator*]` across every generated project, following xcodebuild's `-xcconfig` and `buildsetting=value`:

```bash
PackageToTuistProject ./Packages --xcconfig Config/Packages.xcconfig
PackageToTuistProject ./Packages 'EXCLUDED_ARCHS[sdk=iphonesimulator*]=x86_64' SWIFT_STRICT_CONCURRENCY=complete
```

**`--xcconfig`** attaches one xcconfig to the Debug and Release configurations of every project. A relative path is emitted as `.relativeToRoot(...)`, which Tuist resolves against the directory containing `Tuist.swift`, so the same path works for packages at any depth; absolute paths are emitted verbatim. Values live in the xcconfig, so editing them takes effect on the next `tuist generate` with no regeneration at all.

**`KEY=VALUE` arguments** are baked into the manifests: into each project's `base` settings, so Tuist's synthesized resource bundle targets pick them up, and into each target's, where they replace the generator's own value for that key. Quote arguments whose condition or value would otherwise be read by the shell. A name that isn't a valid build setting is rejected rather than silently ignored, so a mistyped flag is an error.

Precedence runs `KEY=VALUE` over the xcconfig over the generated defaults, which is Xcode's own ordering — target build settings beat an xcconfig. This is the reverse of xcodebuild, where `-xcconfig` overrides settings passed on the command line.

Both are recorded in each package's `.package-description.json` under `generation_options`. Changing an option makes the affected `Project.swift` files stale and they regenerate on the next run; the cached `swift package describe` output is reused, so nothing re-runs SwiftPM.

## External Dependency Validation

The tool checks external dependencies against your `Tuist/Package.swift` and warns about anything missing. Use `--strict-deps` to turn warnings into hard failures in CI.
