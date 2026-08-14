import Foundation

/// Wrapper that includes the tool version alongside the cached package description.
/// When the tool version changes, cached files are automatically invalidated.
struct CachedPackageDescription: Codable {
    let version: String
    /// Fingerprint of the options the last generation ran with. Absent in caches written
    /// before stamping existed, which reads as "unknown" and triggers a regeneration.
    let generationOptions: String?
    let packageDescription: PackageDescription

    enum CodingKeys: String, CodingKey {
        case version = "tool_version"
        case generationOptions = "generation_options"
        case packageDescription = "package_description"
    }
}

/// Reusable utility for loading package descriptions from any Package.swift
/// Uses `swift package describe --type json` and supports caching
struct PackageDescriptionLoader {
    let verbose: Bool

    /// Timeout for each package describe operation (in seconds)
    private let timeoutSeconds: UInt64

    /// Fingerprint of the options generated output depends on, stamped into each cache file
    private let generationStamp: String

    /// Name of the cache file stored next to each Package.swift
    static let cacheFileName = ".package-description.json"

    init(verbose: Bool = false, timeoutSeconds: UInt64 = 30, generationStamp: String = "") {
        self.verbose = verbose
        self.timeoutSeconds = timeoutSeconds
        self.generationStamp = generationStamp
    }

    /// Load package description, using cache if valid, otherwise running `swift package describe`
    func loadPackageDescription(at packagePath: URL) async throws -> PackageDescription {
        // Try cache first
        if let cache = loadCache(at: packagePath) {
            restampIfNeeded(cache, at: packagePath)
            if verbose {
                print("Using cached description for: \(packagePath.deletingLastPathComponent().path)")
            }
            return cache.packageDescription
        }

        // Cache miss - load from swift package describe
        let description = try await loadPackageDescriptionFromSwift(at: packagePath)

        // Cache the result
        do {
            try cacheDescription(description, at: packagePath)
            if verbose {
                print("Cached description for: \(packagePath.deletingLastPathComponent().path)")
            }
        } catch {
            if verbose {
                print("Failed to cache description: \(error.localizedDescription)")
            }
        }

        return description
    }

    /// Load cached description if available and still valid (cache newer than Package.swift, same tool version)
    func loadCachedDescription(at packagePath: URL) -> PackageDescription? {
        loadCache(at: packagePath)?.packageDescription
    }

    /// Rewrite a valid cache whose generation stamp is out of date.
    ///
    /// The description itself is unaffected by generation options, so it is reused as-is;
    /// the point of the write is the file's modification date. It makes the cache newer than
    /// any Project.swift produced under the old options, which is how `ConvertCommand`
    /// recognizes that file as due for regeneration.
    func restampIfNeeded(_ cache: CachedPackageDescription, at packagePath: URL) {
        guard cache.generationOptions != generationStamp else { return }

        do {
            try cacheDescription(cache.packageDescription, at: packagePath)
            if verbose {
                print("Generation options changed, marking for regeneration: \(packagePath.deletingLastPathComponent().path)")
            }
        } catch {
            if verbose {
                print("Failed to restamp cache: \(error.localizedDescription)")
            }
        }
    }

    /// Load the cache file if it is present, parsable, newer than Package.swift, and was
    /// written by this tool version
    func loadCache(at packagePath: URL) -> CachedPackageDescription? {
        let cacheFile = packagePath.deletingLastPathComponent()
            .appendingPathComponent(Self.cacheFileName)

        let fm = FileManager.default
        guard fm.fileExists(atPath: cacheFile.path) else { return nil }

        // Check if cache is newer than Package.swift
        guard let pkgMod = try? fm.attributesOfItem(atPath: packagePath.path)[.modificationDate] as? Date,
              let cacheMod = try? fm.attributesOfItem(atPath: cacheFile.path)[.modificationDate] as? Date,
              cacheMod > pkgMod else { return nil }

        do {
            let data = try Data(contentsOf: cacheFile)
            let cached = try JSONDecoder().decode(CachedPackageDescription.self, from: data)

            // Invalidate cache if tool version has changed
            guard cached.version == toolVersion else {
                if verbose {
                    print("Cache version mismatch for \(packagePath.path): \(cached.version) != \(toolVersion)")
                }
                return nil
            }

            return cached
        } catch {
            if verbose {
                print("Cache read failed for \(packagePath.path): \(error.localizedDescription)")
            }
            return nil
        }
    }

    /// Write description to cache file, including the current tool version and generation stamp
    func cacheDescription(_ description: PackageDescription, at packagePath: URL) throws {
        let cacheFile = packagePath.deletingLastPathComponent()
            .appendingPathComponent(Self.cacheFileName)
        let cached = CachedPackageDescription(
            version: toolVersion,
            generationOptions: generationStamp,
            packageDescription: description
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(cached)
        try data.write(to: cacheFile)
    }

    /// Load package description using `swift package describe --type json` with timeout
    func loadPackageDescriptionFromSwift(at packagePath: URL) async throws -> PackageDescription {
        let packageDirectory = packagePath.deletingLastPathComponent()

        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        process.arguments = ["swift", "package", "describe", "--type", "json"]
        process.currentDirectoryURL = packageDirectory

        let outputPipe = Pipe()
        let errorPipe = Pipe()
        process.standardOutput = outputPipe
        process.standardError = errorPipe

        if verbose {
            print("Loading package description: \(packageDirectory.path)")
        }

        // Read pipe output in buffered chunks (not byte-by-byte) to avoid blocking
        // the process when the pipe buffer fills up.
        let outputTask = Task {
            try outputPipe.fileHandleForReading.readToEnd() ?? Data()
        }

        let errorTask = Task {
            try errorPipe.fileHandleForReading.readToEnd() ?? Data()
        }

        try process.run()

        // Wait for process with timeout
        let completed = await waitForProcessWithTimeout(process: process, timeoutSeconds: timeoutSeconds)

        if !completed {
            // Process timed out - kill it
            process.terminate()
            // Give it a moment to terminate gracefully
            try? await Task.sleep(nanoseconds: 100_000_000) // 100ms
            if process.isRunning {
                // Force kill if still running
                kill(process.processIdentifier, SIGKILL)
            }

            // Cancel reading tasks
            outputTask.cancel()
            errorTask.cancel()

            throw LoaderError.timeout(packageDirectory.path, timeoutSeconds)
        }

        let outputData = try await outputTask.value
        let errorData = try await errorTask.value

        if process.terminationStatus != 0 {
            let errorMessage = String(data: errorData, encoding: .utf8) ?? "Unknown error"
            throw LoaderError.packageDescribeFailed(packageDirectory.path, errorMessage)
        }

        do {
            let decoder = JSONDecoder()
            return try decoder.decode(PackageDescription.self, from: outputData)
        } catch {
            throw LoaderError.jsonDecodingFailed(packageDirectory.path, error.localizedDescription)
        }
    }

    /// Wait for a process to complete with a timeout (non-blocking polling)
    func waitForProcessWithTimeout(process: Process, timeoutSeconds: UInt64) async -> Bool {
        let pollIntervalNanoseconds: UInt64 = 100_000_000 // 100ms
        let maxPolls = (timeoutSeconds * 1_000_000_000) / pollIntervalNanoseconds

        for _ in 0..<maxPolls {
            if !process.isRunning {
                return true
            }
            try? await Task.sleep(nanoseconds: pollIntervalNanoseconds)
        }

        // Final check
        return !process.isRunning
    }

    enum LoaderError: LocalizedError {
        case packageDescribeFailed(String, String)
        case jsonDecodingFailed(String, String)
        case timeout(String, UInt64)

        var errorDescription: String? {
            switch self {
            case .packageDescribeFailed(let path, let message):
                return "Failed to describe package at \(path): \(message)"
            case .jsonDecodingFailed(let path, let message):
                return "Failed to decode package JSON at \(path): \(message)"
            case .timeout(let path, let seconds):
                return "Timed out after \(seconds)s loading package at \(path)"
            }
        }
    }
}
