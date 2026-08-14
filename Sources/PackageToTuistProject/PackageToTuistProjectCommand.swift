import ArgumentParser

/// The current version of the PackageToTuistProject tool.
/// Used in cache files to auto-invalidate when a new release is made.
let toolVersion = "0.2.0"

@main
struct PackageToTuistProject: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "PackageToTuistProject",
        abstract: "Convert Swift Package.swift files to Tuist Project.swift files",
        version: toolVersion
    )

    @Argument(help: "Root directory containing Swift packages")
    var rootDirectory: String = "."

    @Option(name: .long, help: "Bundle ID prefix for generated targets")
    var bundleIdPrefix: String = "com.example"

    @Option(name: .long, help: "Default product type (staticFramework, framework, staticLibrary)")
    var productType: String = "staticFramework"

    @Option(name: .long, help: "Path to Tuist directory for dependency validation")
    var tuistDir: String? = nil

    @Flag(name: .long, help: "Preview changes without writing files")
    var dryRun: Bool = false

    @Flag(name: .shortAndLong, help: "Enable verbose output")
    var verbose: Bool = false

    @Flag(name: .long, help: "Regenerate all Project.swift files, ignoring timestamps")
    var force: Bool = false

    @Option(name: .long, parsing: .upToNextOption, help: "Filter to specific platforms (can be repeated). Valid values: ios, macos, tvos, watchos, visionos")
    var platform: [SupportedPlatform] = []

    @Flag(name: .long, help: "Fail with a non-zero exit code if dependency validation finds issues")
    var strictDeps: Bool = false

    @Flag(name: .long, help: "Emit Tuist buildableFolders instead of sources/resources globs (opt-in; requires Tuist >= 4.195.3 — https://github.com/tuist/tuist/releases/tag/4.195.3)")
    var buildableFolders: Bool = false

    @Option(name: .long, help: "xcconfig applied to every generated project's Debug and Release configurations. Relative paths resolve against the Tuist root (the directory containing Tuist.swift)")
    var xcconfig: String? = nil

    @Argument(parsing: .allUnrecognized, help: ArgumentHelp(
        "Build settings applied to every generated project, written as KEY=VALUE",
        discussion: "Example: EXCLUDED_ARCHS[sdk=iphonesimulator*]=x86_64",
        valueName: "buildsetting=value"
    ))
    var buildSettingArguments: [String] = []

    func validate() throws {
        do {
            _ = try BuildSetting.parse(buildSettingArguments)
        } catch let error as BuildSetting.ParseError {
            throw ValidationError(error.errorDescription ?? "\(error)")
        }
    }

    func run() async throws {
        let command = ConvertCommand(
            rootDirectory: rootDirectory,
            bundleIdPrefix: bundleIdPrefix,
            productType: productType,
            tuistDir: tuistDir,
            dryRun: dryRun,
            verbose: verbose,
            force: force,
            platformFilter: platform.isEmpty ? nil : Set(platform),
            strictDeps: strictDeps,
            useBuildableFolders: buildableFolders,
            xcconfigPath: xcconfig,
            buildSettings: try BuildSetting.parse(buildSettingArguments)
        )
        try await command.execute()
    }
}
