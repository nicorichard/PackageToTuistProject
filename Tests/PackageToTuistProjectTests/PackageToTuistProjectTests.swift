import Testing
import Foundation
@testable import PackageToTuistProject

// MARK: - StringInterpolation+Indentation Tests

@Suite("StringInterpolation Indentation")
struct StringInterpolationIndentationTests {
    @Test("single-line string passes through unchanged")
    func singleLineUnchanged() {
        let text = "hello world"
        let result = "prefix: \(indented: text)"
        #expect(result == "prefix: hello world")
    }

    @Test("multi-line string gets proper indentation with spaces")
    func multiLineWithSpaces() {
        let text = "line1\nline2\nline3"
        let result = "    \(indented: text)"
        #expect(result == "    line1\n    line2\n    line3")
    }

    @Test("multi-line string gets proper indentation with tabs")
    func multiLineWithTabs() {
        let text = "line1\nline2"
        let result = "\t\t\(indented: text)"
        #expect(result == "\t\tline1\n\t\tline2")
    }

    @Test("empty indent case works correctly")
    func emptyIndent() {
        let text = "line1\nline2"
        let result = "no-indent\(indented: text)"
        #expect(result == "no-indentline1\nline2")
    }

    @Test("preserves empty lines in multi-line string")
    func preservesEmptyLines() {
        let text = "line1\n\nline3"
        let result = "  \(indented: text)"
        #expect(result == "  line1\n  \n  line3")
    }

    @Test("mixed spaces and tabs indentation")
    func mixedIndentation() {
        let text = "a\nb"
        let result = "  \t\(indented: text)"
        #expect(result == "  \ta\n  \tb")
    }

    @Test("works in multi-line string literal context")
    func multiLineStringLiteral() {
        let items = "item1,\nitem2,\nitem3"
        let result = """
            [
                \(indented: items)
            ]
            """
        let expected = """
            [
                item1,
                item2,
                item3
            ]
            """
        #expect(result == expected)
    }
}

// MARK: - LoadingProgress Tests

@Suite("LoadingProgress")
struct LoadingProgressTests {
    @Test("initializes with correct total")
    func initializesWithTotal() async {
        let progress = LoadingProgress(total: 10)
        let completed = await progress.getCompleted()
        let total = await progress.total

        #expect(completed == 0)
        #expect(total == 10)
    }

    @Test("increment increases completed count")
    func incrementIncreasesCount() async {
        let progress = LoadingProgress(total: 5)

        await progress.increment(packageName: "Package1")
        var completed = await progress.getCompleted()
        #expect(completed == 1)

        await progress.increment(packageName: "Package2")
        completed = await progress.getCompleted()
        #expect(completed == 2)
    }

    @Test("incrementFailed increases completed count")
    func incrementFailedIncreasesCount() async {
        let progress = LoadingProgress(total: 5)

        await progress.incrementFailed(path: "FailedPackage", error: "Some error")
        let completed = await progress.getCompleted()
        #expect(completed == 1)
    }

    @Test("incrementSkipped increases completed count")
    func incrementSkippedIncreasesCount() async {
        let progress = LoadingProgress(total: 5)

        await progress.incrementSkipped(packageName: "SkippedPackage", reason: "no library product")
        let completed = await progress.getCompleted()
        #expect(completed == 1)
    }

    @Test("handles concurrent increments correctly")
    func handlesConcurrentIncrements() async {
        let progress = LoadingProgress(total: 100)

        // Run 100 concurrent increments
        await withTaskGroup(of: Void.self) { group in
            for i in 0..<100 {
                group.addTask {
                    await progress.increment(packageName: "Package\(i)")
                }
            }
        }

        let completed = await progress.getCompleted()
        #expect(completed == 100)
    }

    @Test("mixed increment, incrementFailed, and incrementSkipped works correctly")
    func mixedIncrements() async {
        let progress = LoadingProgress(total: 10)

        await progress.increment(packageName: "Success1")
        await progress.incrementFailed(path: "Failed1", error: "Error")
        await progress.incrementSkipped(packageName: "Skipped1", reason: "no library product")
        await progress.increment(packageName: "Success2")
        await progress.incrementFailed(path: "Failed2", error: "Error")

        let completed = await progress.getCompleted()
        #expect(completed == 5)
    }
}

// MARK: - ConvertCommand Tests

@Suite("ConvertCommand")
struct ConvertCommandTests {
    @Test("initializes with correct properties")
    func initializesCorrectly() {
        let command = ConvertCommand(
            rootDirectory: "/path/to/root",
            bundleIdPrefix: "com.example",
            productType: "staticFramework",
            tuistDir: nil,
            dryRun: true,
            verbose: false
        )

        #expect(command.rootDirectory == "/path/to/root")
        #expect(command.bundleIdPrefix == "com.example")
        #expect(command.productType == "staticFramework")
        #expect(command.tuistDir == nil)
        #expect(command.dryRun == true)
        #expect(command.verbose == false)
        #expect(command.force == false)  // Default value
        #expect(command.useBuildableFolders == false)  // Default value
        #expect(command.xcconfigPath == nil)  // Default value
    }

    @Test("initializes with xcconfig path")
    func initializesWithXcconfigPath() {
        let command = ConvertCommand(
            rootDirectory: "/path/to/root",
            bundleIdPrefix: "com.example",
            productType: "staticFramework",
            tuistDir: nil,
            dryRun: false,
            verbose: false,
            xcconfigPath: "Config/Packages.xcconfig"
        )

        #expect(command.xcconfigPath == "Config/Packages.xcconfig")
    }

    @Test("initializes with custom tuist directory")
    func initializesWithTuistDir() {
        let command = ConvertCommand(
            rootDirectory: "/path/to/root",
            bundleIdPrefix: "com.example",
            productType: "framework",
            tuistDir: "/custom/tuist",
            dryRun: false,
            verbose: true
        )

        #expect(command.tuistDir == "/custom/tuist")
        #expect(command.verbose == true)
    }

    @Test("initializes with useBuildableFolders flag set")
    func initializesWithBuildableFolders() {
        let command = ConvertCommand(
            rootDirectory: "/path/to/root",
            bundleIdPrefix: "com.example",
            productType: "staticFramework",
            tuistDir: nil,
            dryRun: false,
            verbose: false,
            useBuildableFolders: true
        )

        #expect(command.useBuildableFolders == true)
    }
}

// MARK: - Parallel Loading Behavior Tests

@Suite("ParallelLoadingBehavior")
struct ParallelLoadingBehaviorTests {
    @Test("TaskGroup processes all items")
    func taskGroupProcessesAllItems() async {
        // Simulate the parallel loading pattern used in ConvertCommand
        let items = Array(0..<20)
        let maxConcurrent = 8

        actor ResultCollector {
            var results: [Int] = []
            func append(_ value: Int) { results.append(value) }
            func getResults() -> [Int] { return results }
        }

        let collector = ResultCollector()

        await withTaskGroup(of: Int.self) { group in
            var inFlight = 0
            var iterator = items.makeIterator()

            // Start initial batch
            while inFlight < maxConcurrent, let item = iterator.next() {
                group.addTask {
                    // Simulate async work
                    try? await Task.sleep(nanoseconds: 1_000_000) // 1ms
                    return item * 2
                }
                inFlight += 1
            }

            // Process results and add new tasks
            for await result in group {
                await collector.append(result)

                if let item = iterator.next() {
                    group.addTask {
                        try? await Task.sleep(nanoseconds: 1_000_000)
                        return item * 2
                    }
                }
            }
        }

        let results = await collector.getResults()
        #expect(results.count == 20)
        // Check all expected results are present (order may vary due to concurrency)
        let expectedResults = Set(items.map { $0 * 2 })
        let actualResults = Set(results)
        #expect(actualResults == expectedResults)
    }

    @Test("TaskGroup handles failures gracefully")
    func taskGroupHandlesFailures() async {
        let items = Array(0..<10)

        actor Counter {
            var successCount = 0
            var failureCount = 0
            func incrementSuccess() { successCount += 1 }
            func incrementFailure() { failureCount += 1 }
            func getCounts() -> (success: Int, failure: Int) {
                return (successCount, failureCount)
            }
        }

        let counter = Counter()

        await withTaskGroup(of: Bool.self) { group in
            for item in items {
                group.addTask {
                    // Simulate some failures (odd numbers fail)
                    return item % 2 == 0
                }
            }

            for await success in group {
                if success {
                    await counter.incrementSuccess()
                } else {
                    await counter.incrementFailure()
                }
            }
        }

        let counts = await counter.getCounts()
        #expect(counts.success == 5) // 0, 2, 4, 6, 8
        #expect(counts.failure == 5) // 1, 3, 5, 7, 9
    }

    @Test("concurrency limit is respected")
    func concurrencyLimitRespected() async {
        let maxConcurrent = 4
        let totalTasks = 20

        actor ConcurrencyTracker {
            var currentConcurrency = 0
            var maxObservedConcurrency = 0

            func taskStarted() {
                currentConcurrency += 1
                if currentConcurrency > maxObservedConcurrency {
                    maxObservedConcurrency = currentConcurrency
                }
            }

            func taskEnded() {
                currentConcurrency -= 1
            }

            func getMaxObserved() -> Int {
                return maxObservedConcurrency
            }
        }

        let tracker = ConcurrencyTracker()
        let items = Array(0..<totalTasks)

        await withTaskGroup(of: Void.self) { group in
            var inFlight = 0
            var iterator = items.makeIterator()

            while inFlight < maxConcurrent, iterator.next() != nil {
                group.addTask {
                    await tracker.taskStarted()
                    try? await Task.sleep(nanoseconds: 10_000_000) // 10ms
                    await tracker.taskEnded()
                }
                inFlight += 1
            }

            for await _ in group {
                if iterator.next() != nil {
                    group.addTask {
                        await tracker.taskStarted()
                        try? await Task.sleep(nanoseconds: 10_000_000)
                        await tracker.taskEnded()
                    }
                }
            }
        }

        let maxObserved = await tracker.getMaxObserved()
        #expect(maxObserved <= maxConcurrent)
    }
}

// MARK: - TuistDependency Tests

@Suite("TuistDependency")
struct TuistDependencyTests {
    @Test("target dependency generates correct Swift code")
    func targetDependencySwiftCode() {
        let dep = TuistDependency.target(name: "MyTarget")
        #expect(dep.swiftCode == ".target(name: \"MyTarget\")")
    }

    @Test("project dependency generates correct Swift code")
    func projectDependencySwiftCode() {
        let dep = TuistDependency.project(path: "../OtherProject", target: "OtherTarget")
        #expect(dep.swiftCode == ".project(target: \"OtherTarget\", path: \"../OtherProject\")")
    }

    @Test("external dependency generates correct Swift code")
    func externalDependencySwiftCode() {
        let dep = TuistDependency.external(name: "Alamofire")
        #expect(dep.swiftCode == ".external(name: \"Alamofire\")")
    }

    @Test("TuistDependency conforms to Equatable")
    func equatable() {
        let dep1 = TuistDependency.target(name: "A")
        let dep2 = TuistDependency.target(name: "A")
        let dep3 = TuistDependency.target(name: "B")

        #expect(dep1 == dep2)
        #expect(dep1 != dep3)
    }

    @Test("TuistDependency conforms to Hashable")
    func hashable() {
        let dep1 = TuistDependency.external(name: "Test")
        let dep2 = TuistDependency.external(name: "Test")

        var set = Set<TuistDependency>()
        set.insert(dep1)
        set.insert(dep2)

        #expect(set.count == 1)
    }
}

// MARK: - TuistTarget.ProductType Tests

@Suite("TuistTarget.ProductType")
struct ProductTypeTests {
    @Test("staticFramework generates correct Swift code")
    func staticFramework() {
        let type = TuistTarget.ProductType.staticFramework
        #expect(type.swiftCode == ".staticFramework")
    }

    @Test("framework generates correct Swift code")
    func framework() {
        let type = TuistTarget.ProductType.framework
        #expect(type.swiftCode == ".framework")
    }

    @Test("staticLibrary generates correct Swift code")
    func staticLibrary() {
        let type = TuistTarget.ProductType.staticLibrary
        #expect(type.swiftCode == ".staticLibrary")
    }

    @Test("unitTests generates correct Swift code")
    func unitTests() {
        let type = TuistTarget.ProductType.unitTests
        #expect(type.swiftCode == ".unitTests")
    }

    @Test("raw values are correct")
    func rawValues() {
        #expect(TuistTarget.ProductType.staticFramework.rawValue == "staticFramework")
        #expect(TuistTarget.ProductType.framework.rawValue == "framework")
        #expect(TuistTarget.ProductType.staticLibrary.rawValue == "staticLibrary")
        #expect(TuistTarget.ProductType.unitTests.rawValue == "unitTests")
    }
}

// MARK: - DependencyRequirement Tests

@Suite("DependencyRequirement")
struct DependencyRequirementTests {
    @Test("range requirement generates from version")
    func rangeRequirement() {
        let req = ExternalDependency.DependencyRequirement.range(from: "1.0.0", to: "2.0.0")
        #expect(req.swiftCode == "from: \"1.0.0\"")
    }

    @Test("exact requirement generates exact version")
    func exactRequirement() {
        let req = ExternalDependency.DependencyRequirement.exact("1.2.3")
        #expect(req.swiftCode == "exact: \"1.2.3\"")
    }

    @Test("branch requirement generates branch")
    func branchRequirement() {
        let req = ExternalDependency.DependencyRequirement.branch("main")
        #expect(req.swiftCode == "branch: \"main\"")
    }

    @Test("revision requirement generates revision")
    func revisionRequirement() {
        let req = ExternalDependency.DependencyRequirement.revision("abc123")
        #expect(req.swiftCode == "revision: \"abc123\"")
    }
}

// MARK: - DependencyCollector Tests

@Suite("DependencyCollector")
struct DependencyCollectorTests {
    @Test("registers local packages correctly")
    func registerLocalPackage() {
        var collector = DependencyCollector()
        collector.registerLocalPackage(
            identity: "MyPackage",
            relativePath: "../MyPackage",
            products: [
                (name: "MyProduct", targets: ["MyTarget"]),
                (name: "AnotherProduct", targets: ["AnotherTarget"])
            ]
        )

        #expect(collector.isLocalPackage(identity: "MyPackage"))
        #expect(collector.isLocalPackage(identity: "mypackage")) // Case insensitive
        #expect(collector.localPackagePath(for: "MyPackage") == "../MyPackage")
    }

    @Test("registers external dependencies correctly")
    func registerExternalDependency() {
        var collector = DependencyCollector()
        let dep = ExternalDependency(
            identity: "Alamofire",
            url: "https://github.com/Alamofire/Alamofire",
            requirement: .range(from: "5.0.0", to: "6.0.0")
        )

        collector.registerExternalDependency(dep)

        let allDeps = collector.allExternalDependencies()
        #expect(allDeps.count == 1)
        #expect(allDeps[0].identity == "Alamofire")
    }

    @Test("keeps first registered external dependency on duplicate")
    func duplicateExternalDependency() {
        var collector = DependencyCollector()
        let dep1 = ExternalDependency(
            identity: "Package",
            url: "https://example.com/Package",
            requirement: .exact("1.0.0")
        )
        let dep2 = ExternalDependency(
            identity: "package", // Same identity, different case
            url: "https://example.com/Package",
            requirement: .exact("2.0.0")
        )

        collector.registerExternalDependency(dep1)
        collector.registerExternalDependency(dep2)

        let allDeps = collector.allExternalDependencies()
        #expect(allDeps.count == 1)
        #expect(allDeps[0].requirement == .exact("1.0.0"))
    }

    @Test("returns external dependencies sorted by identity")
    func sortedExternalDependencies() {
        var collector = DependencyCollector()
        collector.registerExternalDependency(ExternalDependency(
            identity: "Zebra",
            url: "https://example.com/Zebra",
            requirement: .exact("1.0.0")
        ))
        collector.registerExternalDependency(ExternalDependency(
            identity: "Apple",
            url: "https://example.com/Apple",
            requirement: .exact("1.0.0")
        ))

        let allDeps = collector.allExternalDependencies()
        #expect(allDeps[0].identity == "Apple")
        #expect(allDeps[1].identity == "Zebra")
    }

    @Test("package identity lookup is case insensitive")
    func caseInsensitiveLookup() {
        var collector = DependencyCollector()
        collector.registerLocalPackage(
            identity: "MyPackage",
            relativePath: "../MyPackage",
            products: [(name: "MyProduct", targets: ["MyTarget"])]
        )

        #expect(collector.isLocalPackage(identity: "MYPACKAGE"))
        #expect(collector.isLocalPackage(identity: "mypackage"))
        #expect(collector.isLocalPackage(identity: "MyPackage"))
        #expect(collector.localPackagePath(for: "MYPACKAGE") == "../MyPackage")
    }

    @Test("packageIdentity(forProduct:) returns correct package")
    func packageIdentityForProduct() {
        var collector = DependencyCollector()
        collector.registerLocalPackage(
            identity: "MyPackage",
            relativePath: "../MyPackage",
            products: [
                (name: "ProductA", targets: ["TargetA"]),
                (name: "ProductB", targets: ["TargetB"])
            ]
        )

        #expect(collector.packageIdentity(forProduct: "ProductA") == "MyPackage")
        #expect(collector.packageIdentity(forProduct: "ProductB") == "MyPackage")
        #expect(collector.packageIdentity(forProduct: "Unknown") == nil)
    }

    @Test("classifyDependency returns target for same-package dependencies")
    func classifyTargetDependency() {
        let collector = DependencyCollector()

        let result = collector.classifyDependency(
            productName: "MyTarget",
            currentPackagePath: URL(fileURLWithPath: "/path/to/package"),
            targetDependencies: ["MyTarget", "OtherTarget"],
            descriptions: [:]
        )

        #expect(result == .target(name: "MyTarget"))
    }

    @Test("classifyDependency returns external for unknown products")
    func classifyExternalDependency() {
        let collector = DependencyCollector()

        let result = collector.classifyDependency(
            productName: "Alamofire",
            currentPackagePath: URL(fileURLWithPath: "/path/to/package"),
            targetDependencies: [],
            descriptions: [:]
        )

        #expect(result == .external(name: "Alamofire"))
    }

    @Test("classifyDependency returns project for local package products")
    func classifyProjectDependency() {
        var collector = DependencyCollector()
        collector.registerLocalPackage(
            identity: "OtherPackage",
            relativePath: "../OtherPackage",
            products: [(name: "OtherProduct", targets: ["OtherTarget"])]
        )

        let result = collector.classifyDependency(
            productName: "OtherProduct",
            currentPackagePath: URL(fileURLWithPath: "/path/to/package"),
            targetDependencies: [],
            descriptions: [:]
        )

        #expect(result == .project(path: "../OtherPackage", target: "OtherProduct"))
    }

    @Test("targets(forProduct:) returns correct targets for single-target product")
    func targetsForProductSingleTarget() {
        var collector = DependencyCollector()
        collector.registerLocalPackage(
            identity: "MyPackage",
            relativePath: "../MyPackage",
            products: [(name: "MyProduct", targets: ["MyTarget"])]
        )

        let targets = collector.targets(forProduct: "MyProduct")
        #expect(targets == ["MyTarget"])
    }

    @Test("targets(forProduct:) returns correct targets for multi-target product")
    func targetsForProductMultiTarget() {
        var collector = DependencyCollector()
        collector.registerLocalPackage(
            identity: "MyPackage",
            relativePath: "../MyPackage",
            products: [(name: "MyProduct", targets: ["TargetA", "TargetB", "TargetC"])]
        )

        let targets = collector.targets(forProduct: "MyProduct")
        #expect(targets == ["TargetA", "TargetB", "TargetC"])
    }

    @Test("targets(forProduct:) returns nil for unknown product")
    func targetsForProductUnknown() {
        var collector = DependencyCollector()
        collector.registerLocalPackage(
            identity: "MyPackage",
            relativePath: "../MyPackage",
            products: [(name: "MyProduct", targets: ["MyTarget"])]
        )

        let targets = collector.targets(forProduct: "UnknownProduct")
        #expect(targets == nil)
    }

    @Test("handles multiple products with different target counts")
    func multipleProductsWithDifferentTargets() {
        var collector = DependencyCollector()
        collector.registerLocalPackage(
            identity: "MyPackage",
            relativePath: "../MyPackage",
            products: [
                (name: "ProductA", targets: ["TargetA"]),
                (name: "ProductB", targets: ["TargetB1", "TargetB2"]),
                (name: "ProductC", targets: ["TargetC1", "TargetC2", "TargetC3"])
            ]
        )

        #expect(collector.targets(forProduct: "ProductA") == ["TargetA"])
        #expect(collector.targets(forProduct: "ProductB") == ["TargetB1", "TargetB2"])
        #expect(collector.targets(forProduct: "ProductC") == ["TargetC1", "TargetC2", "TargetC3"])
        #expect(collector.packageIdentity(forProduct: "ProductA") == "MyPackage")
        #expect(collector.packageIdentity(forProduct: "ProductB") == "MyPackage")
        #expect(collector.packageIdentity(forProduct: "ProductC") == "MyPackage")
    }
}

// MARK: - PackageDescription JSON Parsing Tests

@Suite("PackageDescription")
struct PackageDescriptionTests {
    @Test("decodes minimal package JSON")
    func decodeMinimalPackage() throws {
        let json = """
        {
            "name": "TestPackage",
            "path": "/path/to/package",
            "products": [],
            "targets": []
        }
        """

        let data = json.data(using: .utf8)!
        let package = try JSONDecoder().decode(PackageDescription.self, from: data)

        #expect(package.name == "TestPackage")
        #expect(package.path == "/path/to/package")
        #expect(package.products.isEmpty)
        #expect(package.targets.isEmpty)
        #expect(package.platforms == nil)
        #expect(package.dependencies == nil)
    }

    @Test("decodes package with platforms")
    func decodeWithPlatforms() throws {
        let json = """
        {
            "name": "TestPackage",
            "path": "/path",
            "platforms": [
                {"name": "ios", "version": "15.0"},
                {"name": "macos", "version": "12.0"}
            ],
            "products": [],
            "targets": []
        }
        """

        let data = json.data(using: .utf8)!
        let package = try JSONDecoder().decode(PackageDescription.self, from: data)

        #expect(package.platforms?.count == 2)
        #expect(package.platforms?[0].name == "ios")
        #expect(package.platforms?[0].version == "15.0")
    }

    @Test("decodes product with library type")
    func decodeLibraryProduct() throws {
        let json = """
        {
            "name": "TestPackage",
            "path": "/path",
            "products": [
                {
                    "name": "MyLibrary",
                    "targets": ["MyTarget"],
                    "type": {"library": ["automatic"]}
                }
            ],
            "targets": []
        }
        """

        let data = json.data(using: .utf8)!
        let package = try JSONDecoder().decode(PackageDescription.self, from: data)

        #expect(package.products.count == 1)
        #expect(package.products[0].name == "MyLibrary")
        #expect(package.products[0].type.library != nil)
        #expect(package.products[0].type.executable == nil)
    }

    @Test("decodes product with executable type")
    func decodeExecutableProduct() throws {
        let json = """
        {
            "name": "TestPackage",
            "path": "/path",
            "products": [
                {
                    "name": "MyTool",
                    "targets": ["MyTarget"],
                    "type": {"executable": null}
                }
            ],
            "targets": []
        }
        """

        let data = json.data(using: .utf8)!
        let package = try JSONDecoder().decode(PackageDescription.self, from: data)

        #expect(package.products.count == 1)
        #expect(package.products[0].name == "MyTool")
        #expect(package.products[0].type.executable == true)
    }

    @Test("decodes target with dependencies")
    func decodeTargetWithDependencies() throws {
        let json = """
        {
            "name": "TestPackage",
            "path": "/path",
            "products": [],
            "targets": [
                {
                    "name": "MyTarget",
                    "type": "library",
                    "path": "Sources/MyTarget",
                    "target_dependencies": ["OtherTarget"],
                    "product_dependencies": ["Alamofire"]
                }
            ]
        }
        """

        let data = json.data(using: .utf8)!
        let package = try JSONDecoder().decode(PackageDescription.self, from: data)

        #expect(package.targets.count == 1)
        #expect(package.targets[0].name == "MyTarget")
        #expect(package.targets[0].type == "library")
        #expect(package.targets[0].path == "Sources/MyTarget")
        #expect(package.targets[0].targetDependencies == ["OtherTarget"])
        #expect(package.targets[0].productDependencies == ["Alamofire"])
    }

    @Test("decodes target with resources")
    func decodeTargetWithResources() throws {
        let json = """
        {
            "name": "TestPackage",
            "path": "/path",
            "products": [],
            "targets": [
                {
                    "name": "MyTarget",
                    "type": "library",
                    "path": "Sources/MyTarget",
                    "resources": [
                        {"path": "Resources/image.png", "rule": {"process": {}}},
                        {"path": "Resources/data.json", "rule": {"copy": {}}}
                    ]
                }
            ]
        }
        """

        let data = json.data(using: .utf8)!
        let package = try JSONDecoder().decode(PackageDescription.self, from: data)

        #expect(package.targets[0].resources?.count == 2)
        #expect(package.targets[0].resources?[0].path == "Resources/image.png")
        #expect(package.targets[0].resources?[0].rule.process != nil)
        #expect(package.targets[0].resources?[1].rule.copy != nil)
    }

    @Test("decodes package dependencies with URL")
    func decodeURLDependency() throws {
        let json = """
        {
            "name": "TestPackage",
            "path": "/path",
            "products": [],
            "targets": [],
            "dependencies": [
                {
                    "identity": "alamofire",
                    "type": "sourceControl",
                    "url": "https://github.com/Alamofire/Alamofire",
                    "requirement": {
                        "range": [{"lower_bound": "5.0.0", "upper_bound": "6.0.0"}]
                    }
                }
            ]
        }
        """

        let data = json.data(using: .utf8)!
        let package = try JSONDecoder().decode(PackageDescription.self, from: data)

        #expect(package.dependencies?.count == 1)
        #expect(package.dependencies?[0].identity == "alamofire")
        #expect(package.dependencies?[0].type == "sourceControl")
        #expect(package.dependencies?[0].url == "https://github.com/Alamofire/Alamofire")
        #expect(package.dependencies?[0].requirement?.range?[0].lowerBound == "5.0.0")
    }

    @Test("decodes local file system dependency")
    func decodeFileSystemDependency() throws {
        let json = """
        {
            "name": "TestPackage",
            "path": "/path",
            "products": [],
            "targets": [],
            "dependencies": [
                {
                    "identity": "localpackage",
                    "type": "fileSystem",
                    "path": "../LocalPackage"
                }
            ]
        }
        """

        let data = json.data(using: .utf8)!
        let package = try JSONDecoder().decode(PackageDescription.self, from: data)

        #expect(package.dependencies?[0].type == "fileSystem")
        #expect(package.dependencies?[0].path == "../LocalPackage")
    }

    @Test("decodes exact version requirement")
    func decodeExactRequirement() throws {
        let json = """
        {
            "name": "TestPackage",
            "path": "/path",
            "products": [],
            "targets": [],
            "dependencies": [
                {
                    "identity": "package",
                    "type": "sourceControl",
                    "url": "https://example.com/Package",
                    "requirement": {"exact": ["1.2.3"]}
                }
            ]
        }
        """

        let data = json.data(using: .utf8)!
        let package = try JSONDecoder().decode(PackageDescription.self, from: data)

        #expect(package.dependencies?[0].requirement?.exact == ["1.2.3"])
    }

    @Test("decodes branch requirement")
    func decodeBranchRequirement() throws {
        let json = """
        {
            "name": "TestPackage",
            "path": "/path",
            "products": [],
            "targets": [],
            "dependencies": [
                {
                    "identity": "package",
                    "type": "sourceControl",
                    "url": "https://example.com/Package",
                    "requirement": {"branch": ["main"]}
                }
            ]
        }
        """

        let data = json.data(using: .utf8)!
        let package = try JSONDecoder().decode(PackageDescription.self, from: data)

        #expect(package.dependencies?[0].requirement?.branch == ["main"])
    }

    @Test("hasLibraryProduct returns true when package has library product")
    func hasLibraryProductTrue() throws {
        let json = """
        {
            "name": "TestPackage",
            "path": "/path",
            "products": [
                {"name": "MyLibrary", "targets": ["MyTarget"], "type": {"library": ["automatic"]}}
            ],
            "targets": []
        }
        """

        let data = json.data(using: .utf8)!
        let package = try JSONDecoder().decode(PackageDescription.self, from: data)

        #expect(package.hasLibraryProduct == true)
    }

    @Test("hasLibraryProduct returns false when package has only executable products")
    func hasLibraryProductFalseForExecutable() throws {
        let json = """
        {
            "name": "TestPackage",
            "path": "/path",
            "products": [
                {"name": "MyTool", "targets": ["MyTarget"], "type": {"executable": null}}
            ],
            "targets": []
        }
        """

        let data = json.data(using: .utf8)!
        let package = try JSONDecoder().decode(PackageDescription.self, from: data)

        #expect(package.hasLibraryProduct == false)
    }

    @Test("hasLibraryProduct returns false when package has no products")
    func hasLibraryProductFalseForEmpty() throws {
        let json = """
        {
            "name": "TestPackage",
            "path": "/path",
            "products": [],
            "targets": []
        }
        """

        let data = json.data(using: .utf8)!
        let package = try JSONDecoder().decode(PackageDescription.self, from: data)

        #expect(package.hasLibraryProduct == false)
    }

    @Test("hasLibraryProduct returns true when package has mixed products including library")
    func hasLibraryProductTrueForMixed() throws {
        let json = """
        {
            "name": "TestPackage",
            "path": "/path",
            "products": [
                {"name": "MyTool", "targets": ["ToolTarget"], "type": {"executable": null}},
                {"name": "MyLibrary", "targets": ["LibTarget"], "type": {"library": ["automatic"]}}
            ],
            "targets": []
        }
        """

        let data = json.data(using: .utf8)!
        let package = try JSONDecoder().decode(PackageDescription.self, from: data)

        #expect(package.hasLibraryProduct == true)
    }
}

// MARK: - PackageConverter Tests

@Suite("PackageConverter")
struct PackageConverterTests {
    @Test("converts simple package to Tuist project")
    func convertSimplePackage() throws {
        let converter = PackageConverter(
            bundleIdPrefix: "com.example",
            productType: "staticFramework"
        )

        let packageJSON = """
        {
            "name": "MyPackage",
            "path": "/path/to/MyPackage",
            "platforms": [{"name": "ios", "version": "15.0"}],
            "products": [{"name": "MyPackage", "targets": ["MyTarget"], "type": {"library": ["automatic"]}}],
            "targets": [
                {
                    "name": "MyTarget",
                    "type": "library",
                    "path": "Sources/MyTarget"
                }
            ]
        }
        """

        let package = try! JSONDecoder().decode(
            PackageDescription.self,
            from: packageJSON.data(using: .utf8)!
        )

        let collector = DependencyCollector()
        let project = try converter.convert(
            package: package,
            packagePath: URL(fileURLWithPath: "/path/to/MyPackage/Package.swift"),
            collector: collector,
            allDescriptions: [:]
        )

        #expect(project!.name == "MyPackage")
        #expect(project!.targets.count == 1)
        #expect(project!.targets[0].name == "MyTarget")
        #expect(project!.targets[0].bundleId == "com.example.MyTarget")
        #expect(project!.targets[0].product == .staticFramework)
    }

    @Test("skips executable targets")
    func skipsExecutableTargets() throws {
        let converter = PackageConverter(
            bundleIdPrefix: "com.example",
            productType: "staticFramework"
        )

        let packageJSON = """
        {
            "name": "MyPackage",
            "path": "/path/to/MyPackage",
            "platforms": [{"name": "ios", "version": "15.0"}],
            "products": [],
            "targets": [
                {"name": "MyLib", "type": "library", "path": "Sources/MyLib"},
                {"name": "MyTool", "type": "executable", "path": "Sources/MyTool"}
            ]
        }
        """

        let package = try! JSONDecoder().decode(
            PackageDescription.self,
            from: packageJSON.data(using: .utf8)!
        )

        let collector = DependencyCollector()
        let project = try converter.convert(
            package: package,
            packagePath: URL(fileURLWithPath: "/path/to/Package.swift"),
            collector: collector,
            allDescriptions: [:]
        )

        #expect(project!.targets.count == 1)
        #expect(project!.targets[0].name == "MyLib")
    }

    @Test("converts test targets to unitTests product type")
    func convertsTestTargets() throws {
        let converter = PackageConverter(
            bundleIdPrefix: "com.example",
            productType: "staticFramework"
        )

        let packageJSON = """
        {
            "name": "MyPackage",
            "path": "/path/to/MyPackage",
            "platforms": [{"name": "ios", "version": "15.0"}],
            "products": [],
            "targets": [
                {"name": "MyLibTests", "type": "test", "path": "Tests/MyLibTests"}
            ]
        }
        """

        let package = try! JSONDecoder().decode(
            PackageDescription.self,
            from: packageJSON.data(using: .utf8)!
        )

        let collector = DependencyCollector()
        let project = try converter.convert(
            package: package,
            packagePath: URL(fileURLWithPath: "/path/to/Package.swift"),
            collector: collector,
            allDescriptions: [:]
        )

        #expect(project!.targets[0].product == .unitTests)
    }

    @Test("uses default platforms when platforms is nil")
    func usesDefaultPlatformsWhenNil() throws {
        let converter = PackageConverter(
            bundleIdPrefix: "com.example",
            productType: "staticFramework"
        )

        let packageJSON = """
        {
            "name": "MyPackage",
            "path": "/path/to/MyPackage",
            "products": [],
            "targets": [
                {"name": "MyTarget", "type": "library", "path": "Sources/MyTarget"}
            ]
        }
        """

        let package = try! JSONDecoder().decode(
            PackageDescription.self,
            from: packageJSON.data(using: .utf8)!
        )

        let collector = DependencyCollector()
        let project = try converter.convert(
            package: package,
            packagePath: URL(fileURLWithPath: "/path/to/Package.swift"),
            collector: collector,
            allDescriptions: [:]
        )

        // Should have all 5 default platforms
        let target = project!.targets[0]
        #expect(target.destinations.contains(".iOS"))
        #expect(target.destinations.contains(".macOS"))
        #expect(target.destinations.contains(".tvOS"))
        #expect(target.destinations.contains(".watchOS"))
        #expect(target.destinations.contains(".visionOS"))

        // Should have multiplatform deployment targets with SPM safe minimums
        #expect(target.deploymentTargets?.contains("iOS: \"12.0\"") == true)
        #expect(target.deploymentTargets?.contains("macOS: \"10.13\"") == true)
        #expect(target.deploymentTargets?.contains("tvOS: \"12.0\"") == true)
        #expect(target.deploymentTargets?.contains("watchOS: \"4.0\"") == true)
        #expect(target.deploymentTargets?.contains("visionOS: \"1.0\"") == true)
    }

    @Test("uses default platforms when platforms is empty array")
    func usesDefaultPlatformsWhenEmpty() throws {
        let converter = PackageConverter(
            bundleIdPrefix: "com.example",
            productType: "staticFramework"
        )

        let packageJSON = """
        {
            "name": "MyPackage",
            "path": "/path/to/MyPackage",
            "platforms": [],
            "products": [],
            "targets": [
                {"name": "MyTarget", "type": "library", "path": "Sources/MyTarget"}
            ]
        }
        """

        let package = try! JSONDecoder().decode(
            PackageDescription.self,
            from: packageJSON.data(using: .utf8)!
        )

        let collector = DependencyCollector()
        let project = try converter.convert(
            package: package,
            packagePath: URL(fileURLWithPath: "/path/to/Package.swift"),
            collector: collector,
            allDescriptions: [:]
        )

        // Should have all 5 default platforms
        let target = project!.targets[0]
        #expect(target.destinations.contains(".iOS"))
        #expect(target.destinations.contains(".macOS"))
        #expect(target.destinations.contains(".tvOS"))
        #expect(target.destinations.contains(".watchOS"))
        #expect(target.destinations.contains(".visionOS"))
    }

    @Test("default platforms match SPM safe minimums")
    func defaultPlatformsMatchSPMSafeMinimums() throws {
        // Verify that the static default platforms are exactly the SPM safe minimums
        let defaults = PackageConverter.defaultPlatforms
        #expect(defaults.count == 5)

        let byName = Dictionary(uniqueKeysWithValues: defaults.map { ($0.name.lowercased(), $0.version) })
        #expect(byName["ios"] == "12.0")
        #expect(byName["macos"] == "10.13")
        #expect(byName["tvos"] == "12.0")
        #expect(byName["watchos"] == "4.0")
        #expect(byName["visionos"] == "1.0")
    }

    @Test("uses correct destination for macOS platform")
    func macOSDestination() throws {
        let converter = PackageConverter(
            bundleIdPrefix: "com.example",
            productType: "staticFramework"
        )

        let packageJSON = """
        {
            "name": "MyPackage",
            "path": "/path/to/MyPackage",
            "platforms": [{"name": "macos", "version": "12.0"}],
            "products": [],
            "targets": [
                {"name": "MyTarget", "type": "library", "path": "Sources/MyTarget"}
            ]
        }
        """

        let package = try! JSONDecoder().decode(
            PackageDescription.self,
            from: packageJSON.data(using: .utf8)!
        )

        let collector = DependencyCollector()
        let project = try converter.convert(
            package: package,
            packagePath: URL(fileURLWithPath: "/path/to/Package.swift"),
            collector: collector,
            allDescriptions: [:]
        )

        #expect(project!.targets[0].destinations == ".macOS")
    }

    @Test("converts target dependencies correctly")
    func convertsTargetDependencies() throws {
        let converter = PackageConverter(
            bundleIdPrefix: "com.example",
            productType: "staticFramework"
        )

        let packageJSON = """
        {
            "name": "MyPackage",
            "path": "/path/to/MyPackage",
            "platforms": [{"name": "ios", "version": "15.0"}],
            "products": [],
            "targets": [
                {"name": "TargetA", "type": "library", "path": "Sources/TargetA"},
                {"name": "TargetB", "type": "library", "path": "Sources/TargetB", "target_dependencies": ["TargetA"]}
            ]
        }
        """

        let package = try! JSONDecoder().decode(
            PackageDescription.self,
            from: packageJSON.data(using: .utf8)!
        )

        let collector = DependencyCollector()
        let project = try converter.convert(
            package: package,
            packagePath: URL(fileURLWithPath: "/path/to/Package.swift"),
            collector: collector,
            allDescriptions: [:]
        )

        let targetB = project!.targets.first { $0.name == "TargetB" }!
        #expect(targetB.dependencies.count == 1)
        #expect(targetB.dependencies[0] == .target(name: "TargetA"))
    }

    @Test("converts external product dependencies correctly")
    func convertsExternalDependencies() throws {
        let converter = PackageConverter(
            bundleIdPrefix: "com.example",
            productType: "staticFramework"
        )

        let packageJSON = """
        {
            "name": "MyPackage",
            "path": "/path/to/MyPackage",
            "platforms": [{"name": "ios", "version": "15.0"}],
            "products": [],
            "targets": [
                {"name": "MyTarget", "type": "library", "path": "Sources/MyTarget", "product_dependencies": ["Alamofire"]}
            ],
            "dependencies": [
                {"identity": "alamofire", "type": "sourceControl", "url": "https://github.com/Alamofire/Alamofire"}
            ]
        }
        """

        let package = try! JSONDecoder().decode(
            PackageDescription.self,
            from: packageJSON.data(using: .utf8)!
        )

        let collector = DependencyCollector()
        let project = try converter.convert(
            package: package,
            packagePath: URL(fileURLWithPath: "/path/to/Package.swift"),
            collector: collector,
            allDescriptions: [:]
        )

        #expect(project!.targets[0].dependencies.count == 1)
        #expect(project!.targets[0].dependencies[0] == .external(name: "Alamofire"))
    }

    @Test("respects different product types")
    func respectsProductType() throws {
        let frameworkConverter = PackageConverter(
            bundleIdPrefix: "com.example",
            productType: "framework"
        )

        let staticLibConverter = PackageConverter(
            bundleIdPrefix: "com.example",
            productType: "staticLibrary"
        )

        let packageJSON = """
        {
            "name": "MyPackage",
            "path": "/path/to/MyPackage",
            "platforms": [{"name": "ios", "version": "15.0"}],
            "products": [],
            "targets": [
                {"name": "MyTarget", "type": "library", "path": "Sources/MyTarget"}
            ]
        }
        """

        let package = try! JSONDecoder().decode(
            PackageDescription.self,
            from: packageJSON.data(using: .utf8)!
        )

        let frameworkProject = try frameworkConverter.convert(
            package: package,
            packagePath: URL(fileURLWithPath: "/path/to/Package.swift"),
            collector: DependencyCollector(),
            allDescriptions: [:]
        )

        let staticLibProject = try staticLibConverter.convert(
            package: package,
            packagePath: URL(fileURLWithPath: "/path/to/Package.swift"),
            collector: DependencyCollector(),
            allDescriptions: [:]
        )

        #expect(frameworkProject!.targets[0].product == .framework)
        #expect(staticLibProject!.targets[0].product == .staticLibrary)
    }

    @Test("resolves multi-target product dependency to individual target dependencies")
    func convertsMultiTargetProductDependency() throws {
        let converter = PackageConverter(
            bundleIdPrefix: "com.example",
            productType: "staticFramework"
        )

        // Package that depends on a multi-target product from another package
        let packageJSON = """
        {
            "name": "ConsumerPackage",
            "path": "/path/to/ConsumerPackage",
            "platforms": [{"name": "ios", "version": "15.0"}],
            "products": [],
            "targets": [
                {
                    "name": "ConsumerTarget",
                    "type": "library",
                    "path": "Sources/ConsumerTarget",
                    "product_dependencies": ["MultiTargetLib"]
                }
            ],
            "dependencies": [
                {"identity": "providerpackage", "type": "fileSystem", "path": "../ProviderPackage"}
            ]
        }
        """

        let package = try! JSONDecoder().decode(
            PackageDescription.self,
            from: packageJSON.data(using: .utf8)!
        )

        // Set up collector with a product that has multiple targets
        var collector = DependencyCollector()
        collector.registerLocalPackage(
            identity: "ProviderPackage",
            relativePath: "../ProviderPackage",
            products: [(name: "MultiTargetLib", targets: ["TargetA", "TargetB"])]
        )

        let project = try converter.convert(
            package: package,
            packagePath: URL(fileURLWithPath: "/path/to/ConsumerPackage/Package.swift"),
            collector: collector,
            allDescriptions: [:]
        )

        // Should have dependencies on both targets from the product
        let consumerTarget = project!.targets.first { $0.name == "ConsumerTarget" }!
        #expect(consumerTarget.dependencies.count == 2)
        #expect(consumerTarget.dependencies.contains(.project(path: "../ProviderPackage", target: "TargetA")))
        #expect(consumerTarget.dependencies.contains(.project(path: "../ProviderPackage", target: "TargetB")))
    }

    @Test("handles multiple products with different target counts correctly")
    func convertsMultipleProductsWithVariousTargets() throws {
        let converter = PackageConverter(
            bundleIdPrefix: "com.example",
            productType: "staticFramework"
        )

        let packageJSON = """
        {
            "name": "ConsumerPackage",
            "path": "/path/to/ConsumerPackage",
            "platforms": [{"name": "ios", "version": "15.0"}],
            "products": [],
            "targets": [
                {
                    "name": "ConsumerTarget",
                    "type": "library",
                    "path": "Sources/ConsumerTarget",
                    "product_dependencies": ["SingleTargetLib", "MultiTargetLib"]
                }
            ],
            "dependencies": [
                {"identity": "providerpackage", "type": "fileSystem", "path": "../ProviderPackage"}
            ]
        }
        """

        let package = try! JSONDecoder().decode(
            PackageDescription.self,
            from: packageJSON.data(using: .utf8)!
        )

        var collector = DependencyCollector()
        collector.registerLocalPackage(
            identity: "ProviderPackage",
            relativePath: "../ProviderPackage",
            products: [
                (name: "SingleTargetLib", targets: ["SingleTarget"]),
                (name: "MultiTargetLib", targets: ["TargetA", "TargetB", "TargetC"])
            ]
        )

        let project = try converter.convert(
            package: package,
            packagePath: URL(fileURLWithPath: "/path/to/ConsumerPackage/Package.swift"),
            collector: collector,
            allDescriptions: [:]
        )

        // Should have 1 + 3 = 4 dependencies
        let consumerTarget = project!.targets.first { $0.name == "ConsumerTarget" }!
        #expect(consumerTarget.dependencies.count == 4)
        #expect(consumerTarget.dependencies.contains(.project(path: "../ProviderPackage", target: "SingleTarget")))
        #expect(consumerTarget.dependencies.contains(.project(path: "../ProviderPackage", target: "TargetA")))
        #expect(consumerTarget.dependencies.contains(.project(path: "../ProviderPackage", target: "TargetB")))
        #expect(consumerTarget.dependencies.contains(.project(path: "../ProviderPackage", target: "TargetC")))
    }

    @Test("deduplicates dependencies when products share targets")
    func deduplicatesSharedTargets() throws {
        let converter = PackageConverter(
            bundleIdPrefix: "com.example",
            productType: "staticFramework"
        )

        // Package that depends on two products that share a common target
        // CoreLib -> [Core, Utils]
        // NetworkLib -> [Network, Utils]
        // Both share "Utils" target
        let packageJSON = """
        {
            "name": "ConsumerPackage",
            "path": "/path/to/ConsumerPackage",
            "platforms": [{"name": "ios", "version": "15.0"}],
            "products": [],
            "targets": [
                {
                    "name": "ConsumerTarget",
                    "type": "library",
                    "path": "Sources/ConsumerTarget",
                    "product_dependencies": ["CoreLib", "NetworkLib"]
                }
            ],
            "dependencies": [
                {"identity": "networkstack", "type": "fileSystem", "path": "../NetworkStack"}
            ]
        }
        """

        let package = try! JSONDecoder().decode(
            PackageDescription.self,
            from: packageJSON.data(using: .utf8)!
        )

        // Set up collector with two products that share the "Utils" target
        var collector = DependencyCollector()
        collector.registerLocalPackage(
            identity: "NetworkStack",
            relativePath: "../NetworkStack",
            products: [
                (name: "CoreLib", targets: ["Core", "Utils"]),
                (name: "NetworkLib", targets: ["Network", "Utils"])
            ]
        )

        let project = try converter.convert(
            package: package,
            packagePath: URL(fileURLWithPath: "/path/to/ConsumerPackage/Package.swift"),
            collector: collector,
            allDescriptions: [:]
        )

        // Should have 3 unique dependencies: Core, Utils, Network (Utils deduplicated)
        let consumerTarget = project!.targets.first { $0.name == "ConsumerTarget" }!
        #expect(consumerTarget.dependencies.count == 3)
        #expect(consumerTarget.dependencies.contains(.project(path: "../NetworkStack", target: "Core")))
        #expect(consumerTarget.dependencies.contains(.project(path: "../NetworkStack", target: "Utils")))
        #expect(consumerTarget.dependencies.contains(.project(path: "../NetworkStack", target: "Network")))

        // Verify order is preserved (Core, Utils from CoreLib, then Network from NetworkLib)
        #expect(consumerTarget.dependencies[0] == .project(path: "../NetworkStack", target: "Core"))
        #expect(consumerTarget.dependencies[1] == .project(path: "../NetworkStack", target: "Utils"))
        #expect(consumerTarget.dependencies[2] == .project(path: "../NetworkStack", target: "Network"))
    }

    @Test("single target product still works correctly")
    func convertsSingleTargetProductDependency() throws {
        let converter = PackageConverter(
            bundleIdPrefix: "com.example",
            productType: "staticFramework"
        )

        let packageJSON = """
        {
            "name": "ConsumerPackage",
            "path": "/path/to/ConsumerPackage",
            "platforms": [{"name": "ios", "version": "15.0"}],
            "products": [],
            "targets": [
                {
                    "name": "ConsumerTarget",
                    "type": "library",
                    "path": "Sources/ConsumerTarget",
                    "product_dependencies": ["SingleLib"]
                }
            ],
            "dependencies": [
                {"identity": "providerpackage", "type": "fileSystem", "path": "../ProviderPackage"}
            ]
        }
        """

        let package = try! JSONDecoder().decode(
            PackageDescription.self,
            from: packageJSON.data(using: .utf8)!
        )

        var collector = DependencyCollector()
        collector.registerLocalPackage(
            identity: "ProviderPackage",
            relativePath: "../ProviderPackage",
            products: [(name: "SingleLib", targets: ["SingleTarget"])]
        )

        let project = try converter.convert(
            package: package,
            packagePath: URL(fileURLWithPath: "/path/to/ConsumerPackage/Package.swift"),
            collector: collector,
            allDescriptions: [:]
        )

        let consumerTarget = project!.targets.first { $0.name == "ConsumerTarget" }!
        #expect(consumerTarget.dependencies.count == 1)
        #expect(consumerTarget.dependencies[0] == .project(path: "../ProviderPackage", target: "SingleTarget"))
    }
}

// MARK: - ProjectWriter Tests

@Suite("ProjectWriter")
struct ProjectWriterTests {
    @Test("generates Project.swift with correct structure")
    func generateBasicProject() {
        let writer = ProjectWriter()
        let project = TuistProject(
            name: "MyProject",
            path: "/path/to/project",
            targets: [
                TuistTarget(
                    name: "MyTarget",
                    product: .staticFramework,
                    bundleId: "com.example.MyTarget",
                    sourcesPath: "Sources/MyTarget",
                    dependencies: [],
                    destinations: ".iOS",
                    deploymentTargets: nil,
                    packageName: "MyProject"                )
            ]
        )

        let output = writer.generate(project: project)

        #expect(output.contains("import ProjectDescription"))
        #expect(output.contains("let project = Project("))
        #expect(output.contains("name: \"MyProject\""))
        #expect(output.contains("targets: ["))
    }

    @Test("generates target with correct properties")
    func generateTarget() {
        let writer = ProjectWriter()
        let project = TuistProject(
            name: "MyProject",
            path: "/path/to/project",
            targets: [
                TuistTarget(
                    name: "MyTarget",
                    product: .framework,
                    bundleId: "com.example.MyTarget",
                    sourcesPath: "Sources/MyTarget",
                    dependencies: [],
                    destinations: ".macOS",
                    deploymentTargets: nil,
                    packageName: "MyProject"                )
            ]
        )

        let output = writer.generate(project: project)

        #expect(output.contains("name: \"MyTarget\""))
        #expect(output.contains("destinations: .macOS"))
        #expect(output.contains("product: .framework"))
        #expect(output.contains("bundleId: \"com.example.MyTarget\""))
        #expect(output.contains("sources: [\"Sources/MyTarget/**\"]"))
        // Check that SPM resource patterns are included
        #expect(output.contains("Sources/MyTarget/**/*.xcassets"))
        #expect(output.contains("Sources/MyTarget/**/*.xib"))
        #expect(output.contains("Sources/MyTarget/**/*.storyboard"))
        #expect(output.contains("Sources/MyTarget/**/*.xcdatamodeld"))
        #expect(output.contains("Sources/MyTarget/**/*.xcmappingmodel"))
        #expect(output.contains("Sources/MyTarget/**/*.lproj/**"))
        #expect(output.contains("Sources/MyTarget/**/*.metal"))
        #expect(output.contains("Sources/MyTarget/**/Resources/**"))
    }

    @Test("generates target with dependencies")
    func generateTargetWithDependencies() {
        let writer = ProjectWriter()
        let project = TuistProject(
            name: "MyProject",
            path: "/path/to/project",
            targets: [
                TuistTarget(
                    name: "MyTarget",
                    product: .staticFramework,
                    bundleId: "com.example.MyTarget",
                    sourcesPath: "Sources/MyTarget",
                    dependencies: [
                        .target(name: "OtherTarget"),
                        .external(name: "Alamofire"),
                        .project(path: "../Other", target: "OtherLib")
                    ],
                    destinations: ".iOS",
                    deploymentTargets: nil,
                    packageName: "MyProject"                )
            ]
        )

        let output = writer.generate(project: project)

        #expect(output.contains("dependencies: ["))
        #expect(output.contains(".target(name: \"OtherTarget\")"))
        #expect(output.contains(".external(name: \"Alamofire\")"))
        #expect(output.contains(".project(target: \"OtherLib\", path: \"../Other\")"))
    }

    @Test("generates multiple targets with commas")
    func generateMultipleTargets() {
        let writer = ProjectWriter()
        let project = TuistProject(
            name: "MyProject",
            path: "/path/to/project",
            targets: [
                TuistTarget(
                    name: "Target1",
                    product: .staticFramework,
                    bundleId: "com.example.Target1",
                    sourcesPath: "Sources/Target1",
                    dependencies: [],
                    destinations: ".iOS",
                    deploymentTargets: nil,
                    packageName: "MyProject"                ),
                TuistTarget(
                    name: "Target2",
                    product: .staticFramework,
                    bundleId: "com.example.Target2",
                    sourcesPath: "Sources/Target2",
                    dependencies: [],
                    destinations: ".iOS",
                    deploymentTargets: nil,
                    packageName: "MyProject"                )
            ]
        )

        let output = writer.generate(project: project)

        #expect(output.contains("Target1"))
        #expect(output.contains("Target2"))
        // Should have comma between targets - the output has ),\n between targets
        #expect(output.contains("),"))
    }

    @Test("omits dependencies section when empty")
    func omitEmptyDependencies() {
        let writer = ProjectWriter()
        let project = TuistProject(
            name: "MyProject",
            path: "/path/to/project",
            targets: [
                TuistTarget(
                    name: "MyTarget",
                    product: .staticFramework,
                    bundleId: "com.example.MyTarget",
                    sourcesPath: "Sources/MyTarget",
                    dependencies: [],
                    destinations: ".iOS",
                    deploymentTargets: nil,
                    packageName: "MyProject"                )
            ]
        )

        let output = writer.generate(project: project)

        // Should NOT contain dependencies key when empty
        #expect(!output.contains("dependencies:"))
    }

    @Test("always includes ENABLE_TESTING_SEARCH_PATHS for reliable transitive dependency support")
    func alwaysIncludesTestingSearchPathsSetting() {
        let writer = ProjectWriter()
        let project = TuistProject(
            name: "MyProject",
            path: "/path/to/project",
            targets: [
                TuistTarget(
                    name: "RegularTarget",
                    product: .staticFramework,
                    bundleId: "com.example.RegularTarget",
                    sourcesPath: "Sources/RegularTarget",
                    dependencies: [],
                    destinations: ".iOS",
                    deploymentTargets: nil,
                    packageName: "MyProject"
                )
            ]
        )

        let output = writer.generate(project: project)

        #expect(output.contains("\"ENABLE_TESTING_SEARCH_PATHS\": \"YES\""))
    }

    // MARK: - Comma Edge Case Tests

    @Test("target with no dependencies has valid comma placement")
    func noDependenciesValidCommas() {
        let writer = ProjectWriter()
        let project = TuistProject(
            name: "MyProject",
            path: "/path/to/project",
            targets: [
                TuistTarget(
                    name: "MyTarget",
                    product: .staticFramework,
                    bundleId: "com.example.MyTarget",
                    sourcesPath: "Sources/MyTarget",
                    dependencies: [],
                    destinations: ".iOS",
                    deploymentTargets: nil,
                    packageName: "MyProject"                )
            ]
        )

        let output = writer.generate(project: project)

        // Should not have double commas
        #expect(!output.contains(",,"))
        // Should not have missing commas before settings (check for valid pattern)
        #expect(output.contains("resources:"))
        #expect(output.contains("settings:"))
    }

    @Test("target with one dependency has valid comma placement")
    func oneDependencyValidCommas() {
        let writer = ProjectWriter()
        let project = TuistProject(
            name: "MyProject",
            path: "/path/to/project",
            targets: [
                TuistTarget(
                    name: "MyTarget",
                    product: .staticFramework,
                    bundleId: "com.example.MyTarget",
                    sourcesPath: "Sources/MyTarget",
                    dependencies: [.target(name: "OtherTarget")],
                    destinations: ".iOS",
                    deploymentTargets: nil,
                    packageName: "MyProject"                )
            ]
        )

        let output = writer.generate(project: project)

        // Should not have double commas
        #expect(!output.contains(",,"))
        // Check resources and dependencies are both present
        #expect(output.contains("resources:"))
        #expect(output.contains("dependencies:"))
        #expect(output.contains("settings:"))
    }

    @Test("target with deploymentTargets has valid comma placement")
    func withDeploymentTargetsValidCommas() {
        let writer = ProjectWriter()
        let project = TuistProject(
            name: "MyProject",
            path: "/path/to/project",
            targets: [
                TuistTarget(
                    name: "MyTarget",
                    product: .staticFramework,
                    bundleId: "com.example.MyTarget",
                    sourcesPath: "Sources/MyTarget",
                    dependencies: [],
                    destinations: ".iOS",
                    deploymentTargets: ".iOS(\"15.0\")",
                    packageName: "MyProject"                )
            ]
        )

        let output = writer.generate(project: project)

        // Should not have double commas
        #expect(!output.contains(",,"))
        #expect(output.contains("deploymentTargets:"))
        #expect(output.contains("sources:"))
    }

    @Test("target without deploymentTargets has valid comma placement")
    func withoutDeploymentTargetsValidCommas() {
        let writer = ProjectWriter()
        let project = TuistProject(
            name: "MyProject",
            path: "/path/to/project",
            targets: [
                TuistTarget(
                    name: "MyTarget",
                    product: .staticFramework,
                    bundleId: "com.example.MyTarget",
                    sourcesPath: "Sources/MyTarget",
                    dependencies: [],
                    destinations: ".iOS",
                    deploymentTargets: nil,
                    packageName: "MyProject"                )
            ]
        )

        let output = writer.generate(project: project)

        // Should not have double commas
        #expect(!output.contains(",,"))
        #expect(!output.contains("deploymentTargets:"))
        #expect(output.contains("bundleId:"))
        #expect(output.contains("sources:"))
    }

    @Test("multiple targets have correct commas between them")
    func multipleTargetsValidCommas() {
        let writer = ProjectWriter()
        let project = TuistProject(
            name: "MyProject",
            path: "/path/to/project",
            targets: [
                TuistTarget(
                    name: "Target1",
                    product: .staticFramework,
                    bundleId: "com.example.Target1",
                    sourcesPath: "Sources/Target1",
                    dependencies: [],
                    destinations: ".iOS",
                    deploymentTargets: nil,
                    packageName: "MyProject"                ),
                TuistTarget(
                    name: "Target2",
                    product: .staticFramework,
                    bundleId: "com.example.Target2",
                    sourcesPath: "Sources/Target2",
                    dependencies: [.target(name: "Target1")],
                    destinations: ".iOS",
                    deploymentTargets: ".iOS(\"15.0\")",
                    packageName: "MyProject"                ),
                TuistTarget(
                    name: "Target3",
                    product: .unitTests,
                    bundleId: "com.example.Target3",
                    sourcesPath: "Tests/Target3",
                    dependencies: [.target(name: "Target1"), .external(name: "Quick")],
                    destinations: ".iOS",
                    deploymentTargets: nil,
                    packageName: "MyProject"                )
            ]
        )

        let output = writer.generate(project: project)

        // Should not have double commas
        #expect(!output.contains(",,"))
        // Should have all three targets
        #expect(output.contains("Target1"))
        #expect(output.contains("Target2"))
        #expect(output.contains("Target3"))
        // Comma between closing parenthesis and next target
        // Count occurrences of ")," which should appear between targets
        let closingParenCommaCount = output.components(separatedBy: "),").count - 1
        // Should have at least 2 occurrences (between targets in the array)
        #expect(closingParenCommaCount >= 2)
    }

    @Test("generated output has no double commas in any configuration")
    func noDoubleCommasInAnyConfiguration() {
        let writer = ProjectWriter()

        // Test various configurations
        let configurations: [(deps: [TuistDependency], deployment: String?)] = [
            ([], nil),
            ([], ".iOS(\"15.0\")"),
            ([.target(name: "A")], nil),
            ([.target(name: "A")], ".iOS(\"15.0\")"),
            ([.target(name: "A"), .external(name: "B")], nil),
            ([.target(name: "A"), .external(name: "B")], ".iOS(\"15.0\")"),
        ]

        for config in configurations {
            let project = TuistProject(
                name: "TestProject",
                path: "/path",
                targets: [
                    TuistTarget(
                        name: "TestTarget",
                        product: .staticFramework,
                        bundleId: "com.test",
                        sourcesPath: "Sources/Test",
                        dependencies: config.deps,
                        destinations: ".iOS",
                        deploymentTargets: config.deployment,
                        packageName: "TestProject"
                    )
                ]
            )

            let output = writer.generate(project: project)
            #expect(!output.contains(",,"), "Double comma found in config: deps=\(config.deps.count), deployment=\(config.deployment ?? "nil")")
        }
    }

    @Test("default mode does not include project-level EXCLUDED_SOURCE_FILE_NAMES")
    func defaultModeOmitsProjectExcludedSourceFileNames() {
        let writer = ProjectWriter()
        let project = TuistProject(
            name: "MyProject",
            path: "/path/to/project",
            targets: [
                TuistTarget(
                    name: "MyTarget",
                    product: .staticFramework,
                    bundleId: "com.example.MyTarget",
                    sourcesPath: "Sources/MyTarget",
                    dependencies: [],
                    destinations: ".iOS",
                    deploymentTargets: nil,
                    packageName: "MyProject"
                )
            ]
        )

        let output = writer.generate(project: project)

        #expect(!output.contains("EXCLUDED_SOURCE_FILE_NAMES"))
    }
}

// MARK: - ProjectWriter Buildable Folders Tests

@Suite("ProjectWriter Buildable Folders")
struct ProjectWriterBuildableFoldersTests {
    @Test("emits buildableFolders and omits sources/resources")
    func emitsBuildableFolders() {
        let writer = ProjectWriter(useBuildableFolders: true)
        let project = TuistProject(
            name: "MyProject",
            path: "/path/to/project",
            targets: [
                TuistTarget(
                    name: "MyTarget",
                    product: .framework,
                    bundleId: "com.example.MyTarget",
                    sourcesPath: "Sources/MyTarget",
                    dependencies: [],
                    destinations: ".macOS",
                    deploymentTargets: nil,
                    packageName: "MyProject"
                )
            ]
        )

        let output = writer.generate(project: project)

        #expect(output.contains("buildableFolders:"))
        #expect(output.contains(".folder(\"Sources/MyTarget\")"))
        #expect(!output.contains("sources:"))
        #expect(!output.contains("resources:"))
    }

    @Test("emits project-level EXCLUDED_SOURCE_FILE_NAMES so it applies to generated bundle targets")
    func excludesDotfilesAtProjectLevel() {
        let writer = ProjectWriter(useBuildableFolders: true)
        let project = TuistProject(
            name: "MyProject",
            path: "/path/to/project",
            targets: [
                TuistTarget(
                    name: "MyTarget",
                    product: .staticFramework,
                    bundleId: "com.example.MyTarget",
                    sourcesPath: "Sources/MyTarget",
                    dependencies: [],
                    destinations: ".iOS",
                    deploymentTargets: nil,
                    packageName: "MyProject"
                )
            ]
        )

        let output = writer.generate(project: project)

        #expect(output.contains("""
            settings: .settings(
                base: [
                    "EXCLUDED_SOURCE_FILE_NAMES": ".*"
                ]
            ),
        """))
    }

    @Test("emits buildableFolders alongside deploymentTargets with valid commas")
    func withDeploymentTargetsValidCommas() {
        let writer = ProjectWriter(useBuildableFolders: true)
        let project = TuistProject(
            name: "MyProject",
            path: "/path/to/project",
            targets: [
                TuistTarget(
                    name: "MyTarget",
                    product: .staticFramework,
                    bundleId: "com.example.MyTarget",
                    sourcesPath: "Sources/MyTarget",
                    dependencies: [],
                    destinations: ".iOS",
                    deploymentTargets: ".iOS(\"15.0\")",
                    packageName: "MyProject"
                )
            ]
        )

        let output = writer.generate(project: project)

        #expect(!output.contains(",,"))
        #expect(output.contains("deploymentTargets:"))
        #expect(output.contains("buildableFolders:"))
    }

    @Test("emits buildableFolders with dependencies and valid commas")
    func withDependenciesValidCommas() {
        let writer = ProjectWriter(useBuildableFolders: true)
        let project = TuistProject(
            name: "MyProject",
            path: "/path/to/project",
            targets: [
                TuistTarget(
                    name: "MyTarget",
                    product: .staticFramework,
                    bundleId: "com.example.MyTarget",
                    sourcesPath: "Sources/MyTarget",
                    dependencies: [.target(name: "OtherTarget")],
                    destinations: ".iOS",
                    deploymentTargets: nil,
                    packageName: "MyProject"
                )
            ]
        )

        let output = writer.generate(project: project)

        #expect(!output.contains(",,"))
        #expect(output.contains("buildableFolders:"))
        #expect(output.contains("dependencies:"))
        #expect(output.contains("settings:"))
    }

    @Test("generated output has no double commas across configurations")
    func noDoubleCommasInAnyConfiguration() {
        let writer = ProjectWriter(useBuildableFolders: true)

        let configurations: [(deps: [TuistDependency], deployment: String?)] = [
            ([], nil),
            ([], ".iOS(\"15.0\")"),
            ([.target(name: "A")], nil),
            ([.target(name: "A")], ".iOS(\"15.0\")"),
            ([.target(name: "A"), .external(name: "B")], nil),
            ([.target(name: "A"), .external(name: "B")], ".iOS(\"15.0\")"),
        ]

        for config in configurations {
            let project = TuistProject(
                name: "TestProject",
                path: "/path",
                targets: [
                    TuistTarget(
                        name: "TestTarget",
                        product: .staticFramework,
                        bundleId: "com.test",
                        sourcesPath: "Sources/Test",
                        dependencies: config.deps,
                        destinations: ".iOS",
                        deploymentTargets: config.deployment,
                        packageName: "TestProject"
                    )
                ]
            )

            let output = writer.generate(project: project)
            #expect(!output.contains(",,"), "Double comma found in config: deps=\(config.deps.count), deployment=\(config.deployment ?? "nil")")
        }
    }
}

// MARK: - ProjectWriter xcconfig Tests

@Suite("ProjectWriter xcconfig")
struct ProjectWriterXcconfigTests {
    private func makeProject() -> TuistProject {
        TuistProject(
            name: "MyProject",
            path: "/path/to/project",
            targets: [
                TuistTarget(
                    name: "MyTarget",
                    product: .staticFramework,
                    bundleId: "com.example.MyTarget",
                    sourcesPath: "Sources/MyTarget",
                    dependencies: [],
                    destinations: ".iOS",
                    deploymentTargets: nil,
                    packageName: "MyProject"
                )
            ]
        )
    }

    @Test("omits configurations when no xcconfig is given")
    func noXcconfigOmitsConfigurations() {
        let output = ProjectWriter().generate(project: makeProject())

        #expect(!output.contains("configurations:"))
        #expect(!output.contains("xcconfig"))
    }

    @Test("applies a relative xcconfig to Debug and Release via relativeToRoot")
    func relativePathUsesRelativeToRoot() {
        let writer = ProjectWriter(xcconfigPath: "Config/Packages.xcconfig")

        let output = writer.generate(project: makeProject())

        #expect(output.contains("""
            settings: .settings(
                configurations: [
                    .debug(name: .debug, xcconfig: .relativeToRoot("Config/Packages.xcconfig")),
                    .release(name: .release, xcconfig: .relativeToRoot("Config/Packages.xcconfig"))
                ]
            ),
        """))
    }

    @Test("emits an absolute xcconfig path as a plain path literal")
    func absolutePathIsEmittedVerbatim() {
        let writer = ProjectWriter(xcconfigPath: "/Users/someone/Config/Packages.xcconfig")

        let output = writer.generate(project: makeProject())

        #expect(output.contains(".debug(name: .debug, xcconfig: \"/Users/someone/Config/Packages.xcconfig\")"))
        #expect(output.contains(".release(name: .release, xcconfig: \"/Users/someone/Config/Packages.xcconfig\")"))
        #expect(!output.contains(".relativeToRoot"))
    }

    @Test("combines xcconfig configurations with buildable folders base settings")
    func combinesWithBuildableFolders() {
        let writer = ProjectWriter(useBuildableFolders: true, xcconfigPath: "Config/Packages.xcconfig")

        let output = writer.generate(project: makeProject())

        #expect(output.contains("""
            settings: .settings(
                base: [
                    "EXCLUDED_SOURCE_FILE_NAMES": ".*"
                ],
                configurations: [
                    .debug(name: .debug, xcconfig: .relativeToRoot("Config/Packages.xcconfig")),
                    .release(name: .release, xcconfig: .relativeToRoot("Config/Packages.xcconfig"))
                ]
            ),
        """))
        #expect(!output.contains(",,"))
    }

    @Test("project settings precede the targets list")
    func settingsPrecedeTargets() {
        let writer = ProjectWriter(xcconfigPath: "Config/Packages.xcconfig")

        let output = writer.generate(project: makeProject())

        let settingsIndex = output.range(of: "settings: .settings(")
        let targetsIndex = output.range(of: "targets: [")
        #expect(settingsIndex != nil)
        #expect(targetsIndex != nil)
        #expect(settingsIndex!.lowerBound < targetsIndex!.lowerBound)
    }
}

// MARK: - BuildSetting Tests

@Suite("BuildSetting")
struct BuildSettingTests {
    @Test("parses a plain assignment")
    func parsesPlainAssignment() throws {
        let setting = try BuildSetting.parse("SWIFT_STRICT_CONCURRENCY=complete")

        #expect(setting.key == "SWIFT_STRICT_CONCURRENCY")
        #expect(setting.value == "complete")
    }

    @Test("keeps a condition's own equals sign in the key")
    func keepsConditionInKey() throws {
        let setting = try BuildSetting.parse("EXCLUDED_ARCHS[sdk=iphonesimulator*]=x86_64")

        #expect(setting.key == "EXCLUDED_ARCHS[sdk=iphonesimulator*]")
        #expect(setting.value == "x86_64")
    }

    @Test("keeps equals signs that appear in the value")
    func keepsEqualsInValue() throws {
        let setting = try BuildSetting.parse("OTHER_SWIFT_FLAGS=-Xfrontend -warn-long-function-bodies=100")

        #expect(setting.key == "OTHER_SWIFT_FLAGS")
        #expect(setting.value == "-Xfrontend -warn-long-function-bodies=100")
    }

    @Test("accepts an empty value")
    func acceptsEmptyValue() throws {
        let setting = try BuildSetting.parse("EXCLUDED_ARCHS=")

        #expect(setting.key == "EXCLUDED_ARCHS")
        #expect(setting.value == "")
    }

    @Test("rejects an argument without an assignment")
    func rejectsMissingAssignment() {
        #expect(throws: BuildSetting.ParseError.notAnAssignment("--verbse")) {
            try BuildSetting.parse("--verbse")
        }
    }

    @Test("rejects an empty name")
    func rejectsEmptyName() {
        #expect(throws: BuildSetting.ParseError.invalidName("")) {
            try BuildSetting.parse("=x86_64")
        }
    }

    @Test("rejects a name with a space")
    func rejectsNameWithSpace() {
        #expect(throws: BuildSetting.ParseError.invalidName("EXCLUDED ARCHS")) {
            try BuildSetting.parse("EXCLUDED ARCHS=x86_64")
        }
    }

    @Test("parses a list of arguments")
    func parsesList() throws {
        let settings = try BuildSetting.parse(["A=1", "B=2"])

        #expect(settings == [BuildSetting(key: "A", value: "1"), BuildSetting(key: "B", value: "2")])
    }
}

// MARK: - ProjectWriter Build Settings Tests

@Suite("ProjectWriter Build Settings")
struct ProjectWriterBuildSettingsTests {
    private func makeProject() -> TuistProject {
        TuistProject(
            name: "MyProject",
            path: "/path/to/project",
            targets: [
                TuistTarget(
                    name: "MyTarget",
                    product: .staticFramework,
                    bundleId: "com.example.MyTarget",
                    sourcesPath: "Sources/MyTarget",
                    dependencies: [],
                    destinations: ".iOS",
                    deploymentTargets: nil,
                    packageName: "MyProject"
                )
            ]
        )
    }

    @Test("emits a build setting in both the project and target base settings")
    func emitsAtBothLevels() {
        let writer = ProjectWriter(
            buildSettings: [BuildSetting(key: "EXCLUDED_ARCHS[sdk=iphonesimulator*]", value: "x86_64")]
        )

        let output = writer.generate(project: makeProject())

        #expect(output.contains("""
            settings: .settings(
                base: [
                    "EXCLUDED_ARCHS[sdk=iphonesimulator*]": "x86_64"
                ]
            ),
        """))
        #expect(output.components(separatedBy: "\"EXCLUDED_ARCHS[sdk=iphonesimulator*]\": \"x86_64\"").count - 1 == 2)
    }

    @Test("a build setting replaces the generator's own value for the same key")
    func overridesGeneratorDefault() {
        let writer = ProjectWriter(
            buildSettings: [BuildSetting(key: "STRING_CATALOG_GENERATE_SYMBOLS", value: "NO")]
        )

        let output = writer.generate(project: makeProject())

        #expect(!output.contains("\"STRING_CATALOG_GENERATE_SYMBOLS\": \"YES\""))
        // Once at the project level, once in the single target — never twice in one dictionary,
        // which would trap at runtime on a duplicate key.
        #expect(output.components(separatedBy: "STRING_CATALOG_GENERATE_SYMBOLS").count - 1 == 2)
    }

    @Test("later occurrences of a key win")
    func lastAssignmentWins() {
        let writer = ProjectWriter(
            buildSettings: [
                BuildSetting(key: "SWIFT_VERSION", value: "5.9"),
                BuildSetting(key: "SWIFT_VERSION", value: "6.0")
            ]
        )

        let output = writer.generate(project: makeProject())

        #expect(output.contains("\"SWIFT_VERSION\": \"6.0\""))
        #expect(!output.contains("\"SWIFT_VERSION\": \"5.9\""))
        #expect(output.components(separatedBy: "SWIFT_VERSION").count - 1 == 2)
    }

    @Test("escapes quotes and backslashes in values")
    func escapesValues() {
        let writer = ProjectWriter(
            buildSettings: [BuildSetting(key: "OTHER_CFLAGS", value: "-DGREETING=\"hi\\there\"")]
        )

        let output = writer.generate(project: makeProject())

        #expect(output.contains("\"OTHER_CFLAGS\": \"-DGREETING=\\\"hi\\\\there\\\"\""))
    }

    @Test("merges with buildable folders and xcconfig without double commas")
    func mergesWithOtherProjectSettings() {
        let writer = ProjectWriter(
            useBuildableFolders: true,
            xcconfigPath: "Config/Packages.xcconfig",
            buildSettings: [BuildSetting(key: "EXCLUDED_ARCHS[sdk=iphonesimulator*]", value: "x86_64")]
        )

        let output = writer.generate(project: makeProject())

        #expect(output.contains("""
            settings: .settings(
                base: [
                    "EXCLUDED_SOURCE_FILE_NAMES": ".*",
                    "EXCLUDED_ARCHS[sdk=iphonesimulator*]": "x86_64"
                ],
                configurations: [
                    .debug(name: .debug, xcconfig: .relativeToRoot("Config/Packages.xcconfig")),
                    .release(name: .release, xcconfig: .relativeToRoot("Config/Packages.xcconfig"))
                ]
            ),
        """))
        #expect(!output.contains(",,"))
    }

    @Test("omits project settings when no options are given")
    func noSettingsOmitsProjectBlock() {
        let output = ProjectWriter().generate(project: makeProject())

        #expect(!output.contains("settings: .settings(\n"))
    }
}

// MARK: - Generation Stamp Tests

@Suite("GenerationStamp")
struct GenerationStampTests {
    private func makeCommand(
        bundleIdPrefix: String = "com.example",
        productType: String = "staticFramework",
        platformFilter: Set<SupportedPlatform>? = nil,
        useBuildableFolders: Bool = false,
        xcconfigPath: String? = nil,
        buildSettings: [BuildSetting] = []
    ) -> ConvertCommand {
        ConvertCommand(
            rootDirectory: "/path/to/root",
            bundleIdPrefix: bundleIdPrefix,
            productType: productType,
            tuistDir: nil,
            dryRun: false,
            verbose: false,
            platformFilter: platformFilter,
            useBuildableFolders: useBuildableFolders,
            xcconfigPath: xcconfigPath,
            buildSettings: buildSettings
        )
    }

    @Test("identical options produce an identical stamp")
    func stableForIdenticalOptions() {
        #expect(makeCommand().generationStamp == makeCommand().generationStamp)
    }

    @Test("options that shape generated output change the stamp", arguments: [
        "bundleIdPrefix", "productType", "platforms", "buildableFolders", "xcconfig", "settings"
    ])
    func changesWithEachOption(option: String) {
        let baseline = makeCommand().generationStamp

        let changed: String
        switch option {
        case "bundleIdPrefix": changed = makeCommand(bundleIdPrefix: "com.other").generationStamp
        case "productType": changed = makeCommand(productType: "framework").generationStamp
        case "platforms": changed = makeCommand(platformFilter: [.iOS]).generationStamp
        case "buildableFolders": changed = makeCommand(useBuildableFolders: true).generationStamp
        case "xcconfig": changed = makeCommand(xcconfigPath: "Config/Packages.xcconfig").generationStamp
        default: changed = makeCommand(buildSettings: [BuildSetting(key: "A", value: "1")]).generationStamp
        }

        #expect(changed != baseline, "Stamp did not change for \(option)")
    }

    @Test("a changed build setting value changes the stamp")
    func changesWithSettingValue() {
        let one = makeCommand(buildSettings: [BuildSetting(key: "A", value: "1")]).generationStamp
        let two = makeCommand(buildSettings: [BuildSetting(key: "A", value: "2")]).generationStamp

        #expect(one != two)
    }

    @Test("platform filter order does not change the stamp")
    func platformOrderIndependent() {
        let one = makeCommand(platformFilter: [.iOS, .macOS]).generationStamp
        let two = makeCommand(platformFilter: [.macOS, .iOS]).generationStamp

        #expect(one == two)
    }
}

// MARK: - Generation Stamp Cache Tests

@Suite("GenerationStamp Cache")
struct GenerationStampCacheTests {
    /// Temp dir holding a Package.swift and a cache file written after it, so the cache is valid.
    private func makeCachedPackage(stamp: String?) throws -> (dir: URL, packagePath: URL, cachePath: URL) {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("GenerationStampTest-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)

        let packagePath = tempDir.appendingPathComponent("Package.swift")
        try "// Package".write(to: packagePath, atomically: true, encoding: .utf8)

        Thread.sleep(forTimeInterval: 0.1)

        let stampField = stamp.map { "\"generation_options\":\"\($0)\"," } ?? ""
        let cachePath = tempDir.appendingPathComponent(PackageScanner.cacheFileName)
        let cacheContent = """
        {"tool_version":"\(toolVersion)",\(stampField)"package_description":{"name":"CachedPackage","path":"/cached","products":[],"targets":[]}}
        """
        try cacheContent.write(to: cachePath, atomically: true, encoding: .utf8)

        return (tempDir, packagePath, cachePath)
    }

    @Test("a stale stamp does not invalidate the cached description")
    func staleStampKeepsDescription() throws {
        let fixture = try makeCachedPackage(stamp: "old-options")
        defer { try? FileManager.default.removeItem(at: fixture.dir) }

        let scanner = PackageScanner(rootDirectory: fixture.dir, generationStamp: "new-options")
        let cached = scanner.loadCachedDescription(at: fixture.packagePath)

        #expect(cached?.name == "CachedPackage")
    }

    @Test("a stale stamp rewrites the cache file so Project.swift is due for regeneration")
    func staleStampRestampsCache() async throws {
        let fixture = try makeCachedPackage(stamp: "old-options")
        defer { try? FileManager.default.removeItem(at: fixture.dir) }

        // A Project.swift generated before the options changed
        let projectPath = fixture.dir.appendingPathComponent("Project.swift")
        try "// stale".write(to: projectPath, atomically: true, encoding: .utf8)

        let scanner = PackageScanner(rootDirectory: fixture.dir, generationStamp: "new-options")
        let description = try await scanner.loadPackageDescription(at: fixture.packagePath)

        // Served from cache, so no `swift package describe` ran
        #expect(description.name == "CachedPackage")

        let decoded = try JSONDecoder().decode(
            CachedPackageDescription.self,
            from: Data(contentsOf: fixture.cachePath)
        )
        #expect(decoded.generationOptions == "new-options")

        let command = ConvertCommand(
            rootDirectory: fixture.dir.path,
            bundleIdPrefix: "com.example",
            productType: "staticFramework",
            tuistDir: nil,
            dryRun: false,
            verbose: false
        )
        #expect(command.needsRegeneration(packagePath: fixture.packagePath))
    }

    @Test("a matching stamp leaves the cache file untouched")
    func matchingStampLeavesCacheAlone() async throws {
        let fixture = try makeCachedPackage(stamp: "same-options")
        defer { try? FileManager.default.removeItem(at: fixture.dir) }

        let before = try FileManager.default.attributesOfItem(atPath: fixture.cachePath.path)[.modificationDate] as? Date

        let scanner = PackageScanner(rootDirectory: fixture.dir, generationStamp: "same-options")
        _ = try await scanner.loadPackageDescription(at: fixture.packagePath)

        let after = try FileManager.default.attributesOfItem(atPath: fixture.cachePath.path)[.modificationDate] as? Date
        #expect(before == after)
    }

    @Test("a cache file predating stamping is restamped")
    func legacyCacheIsRestamped() async throws {
        let fixture = try makeCachedPackage(stamp: nil)
        defer { try? FileManager.default.removeItem(at: fixture.dir) }

        let scanner = PackageScanner(rootDirectory: fixture.dir, generationStamp: "current-options")
        _ = try await scanner.loadPackageDescription(at: fixture.packagePath)

        let decoded = try JSONDecoder().decode(
            CachedPackageDescription.self,
            from: Data(contentsOf: fixture.cachePath)
        )
        #expect(decoded.generationOptions == "current-options")
    }
}

// MARK: - PackageScanner Tests

@Suite("PackageScanner")
struct PackageScannerTests {
    @Test("finds package when root directory itself is a package")
    func findsPackageAtRoot() throws {
        // Create a temporary directory that IS a package (contains Package.swift)
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("PackageScannerTest-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        // Create Package.swift at the root
        let packageSwiftURL = tempDir.appendingPathComponent("Package.swift")
        try "// swift-tools-version: 5.9".write(to: packageSwiftURL, atomically: true, encoding: .utf8)

        let scanner = PackageScanner(rootDirectory: tempDir)
        let packages = try scanner.findPackages()

        #expect(packages.count == 1)
        #expect(packages[0].lastPathComponent == "Package.swift")
        #expect(packages[0].deletingLastPathComponent().standardizedFileURL == tempDir.standardizedFileURL)
    }

    @Test("finds packages in subdirectories")
    func findsPackagesInSubdirectories() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("PackageScannerTest-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        // Create two subdirectories with Package.swift files
        let package1Dir = tempDir.appendingPathComponent("Package1")
        let package2Dir = tempDir.appendingPathComponent("Package2")
        try FileManager.default.createDirectory(at: package1Dir, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: package2Dir, withIntermediateDirectories: true)

        try "// Package1".write(to: package1Dir.appendingPathComponent("Package.swift"), atomically: true, encoding: .utf8)
        try "// Package2".write(to: package2Dir.appendingPathComponent("Package.swift"), atomically: true, encoding: .utf8)

        let scanner = PackageScanner(rootDirectory: tempDir)
        let packages = try scanner.findPackages()

        #expect(packages.count == 2)
        let packageNames = Set(packages.map { $0.deletingLastPathComponent().lastPathComponent })
        #expect(packageNames.contains("Package1"))
        #expect(packageNames.contains("Package2"))
    }

    @Test("finds both root package and subdirectory packages")
    func findsBothRootAndSubdirectoryPackages() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("PackageScannerTest-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        // Create Package.swift at root
        try "// Root package".write(to: tempDir.appendingPathComponent("Package.swift"), atomically: true, encoding: .utf8)

        // Create a subdirectory with Package.swift
        let subDir = tempDir.appendingPathComponent("SubPackage")
        try FileManager.default.createDirectory(at: subDir, withIntermediateDirectories: true)
        try "// Sub package".write(to: subDir.appendingPathComponent("Package.swift"), atomically: true, encoding: .utf8)

        let scanner = PackageScanner(rootDirectory: tempDir)
        let packages = try scanner.findPackages()

        #expect(packages.count == 2)
    }

    @Test("excludes .build directory")
    func excludesBuildDirectory() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("PackageScannerTest-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        // Create Package.swift at root
        try "// Root".write(to: tempDir.appendingPathComponent("Package.swift"), atomically: true, encoding: .utf8)

        // Create .build directory with a Package.swift (should be ignored)
        let buildDir = tempDir.appendingPathComponent(".build").appendingPathComponent("checkouts").appendingPathComponent("SomePackage")
        try FileManager.default.createDirectory(at: buildDir, withIntermediateDirectories: true)
        try "// Should be ignored".write(to: buildDir.appendingPathComponent("Package.swift"), atomically: true, encoding: .utf8)

        let scanner = PackageScanner(rootDirectory: tempDir)
        let packages = try scanner.findPackages()

        #expect(packages.count == 1)
        #expect(packages[0].deletingLastPathComponent().standardizedFileURL == tempDir.standardizedFileURL)
    }

    @Test("returns empty array when no packages found")
    func returnsEmptyWhenNoPackages() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("PackageScannerTest-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        // Create some files but no Package.swift
        try "// Not a package".write(to: tempDir.appendingPathComponent("README.md"), atomically: true, encoding: .utf8)

        let scanner = PackageScanner(rootDirectory: tempDir)
        let packages = try scanner.findPackages()

        #expect(packages.isEmpty)
    }

    @Test("cacheFileName returns expected value")
    func cacheFileNameReturnsExpectedValue() {
        #expect(PackageScanner.cacheFileName == ".package-description.json")
    }

    @Test("loadCachedDescription returns nil when cache file does not exist")
    func loadCachedDescriptionReturnsNilWhenCacheMissing() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("PackageScannerTest-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        // Create Package.swift but no cache file
        let packagePath = tempDir.appendingPathComponent("Package.swift")
        try "// Package".write(to: packagePath, atomically: true, encoding: .utf8)

        let scanner = PackageScanner(rootDirectory: tempDir)
        let cached = scanner.loadCachedDescription(at: packagePath)

        #expect(cached == nil)
    }

    @Test("loadCachedDescription returns nil when cache is older than Package.swift")
    func loadCachedDescriptionReturnsNilWhenCacheIsStale() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("PackageScannerTest-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        // Create cache file first (older)
        let cachePath = tempDir.appendingPathComponent(PackageScanner.cacheFileName)
        let cacheContent = """
        {"tool_version":"\(toolVersion)","package_description":{"name":"TestPackage","path":"/test","products":[],"targets":[],"dependencies":null}}
        """
        try cacheContent.write(to: cachePath, atomically: true, encoding: .utf8)

        Thread.sleep(forTimeInterval: 0.1)

        // Create Package.swift second (newer)
        let packagePath = tempDir.appendingPathComponent("Package.swift")
        try "// Package".write(to: packagePath, atomically: true, encoding: .utf8)

        let scanner = PackageScanner(rootDirectory: tempDir)
        let cached = scanner.loadCachedDescription(at: packagePath)

        #expect(cached == nil)
    }

    @Test("loadCachedDescription returns description when cache is newer than Package.swift")
    func loadCachedDescriptionReturnsCachedWhenValid() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("PackageScannerTest-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        // Create Package.swift first (older)
        let packagePath = tempDir.appendingPathComponent("Package.swift")
        try "// Package".write(to: packagePath, atomically: true, encoding: .utf8)

        Thread.sleep(forTimeInterval: 0.1)

        // Create cache file second (newer)
        let cachePath = tempDir.appendingPathComponent(PackageScanner.cacheFileName)
        let cacheContent = """
        {"tool_version":"\(toolVersion)","package_description":{"name":"CachedPackage","path":"/cached","products":[],"targets":[]}}
        """
        try cacheContent.write(to: cachePath, atomically: true, encoding: .utf8)

        let scanner = PackageScanner(rootDirectory: tempDir)
        let cached = scanner.loadCachedDescription(at: packagePath)

        #expect(cached != nil)
        #expect(cached?.name == "CachedPackage")
    }

    @Test("cacheDescription writes valid JSON file")
    func cacheDescriptionWritesValidJSON() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("PackageScannerTest-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let packagePath = tempDir.appendingPathComponent("Package.swift")
        try "// Package".write(to: packagePath, atomically: true, encoding: .utf8)

        // Create a minimal description to cache
        let description = PackageDescription(
            name: "TestPackage",
            manifestDisplayName: nil,
            path: tempDir.path,
            platforms: nil,
            products: [],
            targets: [],
            dependencies: nil,
            toolsVersion: "5.9"
        )

        let scanner = PackageScanner(rootDirectory: tempDir)
        try scanner.cacheDescription(description, at: packagePath)

        // Verify cache file was written
        let cachePath = tempDir.appendingPathComponent(PackageScanner.cacheFileName)
        #expect(FileManager.default.fileExists(atPath: cachePath.path))

        // Verify it can be read back as CachedPackageDescription with version
        let data = try Data(contentsOf: cachePath)
        let decoded = try JSONDecoder().decode(CachedPackageDescription.self, from: data)
        #expect(decoded.version == toolVersion)
        #expect(decoded.packageDescription.name == "TestPackage")
        #expect(decoded.packageDescription.toolsVersion == "5.9")
    }

    @Test("cacheDescription and loadCachedDescription round trip")
    func cacheRoundTrip() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("PackageScannerTest-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let packagePath = tempDir.appendingPathComponent("Package.swift")
        try "// Package".write(to: packagePath, atomically: true, encoding: .utf8)

        Thread.sleep(forTimeInterval: 0.1)

        let original = PackageDescription(
            name: "RoundTripPackage",
            manifestDisplayName: "Round Trip",
            path: tempDir.path,
            platforms: [PackageDescription.Platform(name: "macos", version: "14.0")],
            products: [
                PackageDescription.Product(
                    name: "MyLib",
                    targets: ["MyTarget"],
                    type: PackageDescription.Product.ProductType(library: ["automatic"], executable: nil)
                )
            ],
            targets: [],
            dependencies: nil,
            toolsVersion: "5.9"
        )

        let scanner = PackageScanner(rootDirectory: tempDir)
        try scanner.cacheDescription(original, at: packagePath)

        let loaded = scanner.loadCachedDescription(at: packagePath)
        #expect(loaded != nil)
        #expect(loaded?.name == "RoundTripPackage")
        #expect(loaded?.manifestDisplayName == "Round Trip")
        #expect(loaded?.platforms?.count == 1)
        #expect(loaded?.products.count == 1)
        #expect(loaded?.hasLibraryProduct == true)
    }
}

// MARK: - ExternalDependency Tests

@Suite("ExternalDependency")
struct ExternalDependencyTests {
    @Test("ExternalDependency conforms to Equatable")
    func equatable() {
        let dep1 = ExternalDependency(
            identity: "Package",
            url: "https://example.com/Package",
            requirement: .exact("1.0.0")
        )
        let dep2 = ExternalDependency(
            identity: "Package",
            url: "https://example.com/Package",
            requirement: .exact("1.0.0")
        )
        let dep3 = ExternalDependency(
            identity: "Package",
            url: "https://example.com/Package",
            requirement: .exact("2.0.0")
        )

        #expect(dep1 == dep2)
        #expect(dep1 != dep3)
    }

    @Test("ExternalDependency conforms to Hashable")
    func hashable() {
        let dep1 = ExternalDependency(
            identity: "Package",
            url: "https://example.com/Package",
            requirement: .branch("main")
        )
        let dep2 = ExternalDependency(
            identity: "Package",
            url: "https://example.com/Package",
            requirement: .branch("main")
        )

        var set = Set<ExternalDependency>()
        set.insert(dep1)
        set.insert(dep2)

        #expect(set.count == 1)
    }
}

// MARK: - Fixture Integration Tests

/// Helper to locate test fixtures
private func fixturesDirectory() -> URL {
    // Get the path to the test file, then navigate to Fixtures
    let testFileURL = URL(fileURLWithPath: #filePath)
    return testFileURL
        .deletingLastPathComponent()  // PackageToTuistProjectTests
        .deletingLastPathComponent()  // Tests
        .appendingPathComponent("Fixtures")
}

@Suite("FixtureIntegration")
struct FixtureIntegrationTests {
    @Test("loads BasicLibrary fixture")
    func loadBasicLibrary() async throws {
        let fixtureURL = fixturesDirectory().appendingPathComponent("BasicLibrary/Package.swift")
        let scanner = PackageScanner(rootDirectory: fixtureURL.deletingLastPathComponent())
        let description = try await scanner.loadPackageDescription(at: fixtureURL)

        #expect(description.name == "BasicLibrary")
        #expect(description.platforms?.count == 1)
        #expect(description.platforms?[0].name == "ios")
        #expect(description.platforms?[0].version == "15.0")
        #expect(description.products.count == 1)
        #expect(description.products[0].name == "BasicLibrary")
        #expect(description.products[0].type.library != nil)
        #expect(description.targets.count == 1)
        #expect(description.targets[0].name == "BasicLibrary")
        #expect(description.targets[0].type == "library")
    }

    @Test("loads MultiTarget fixture with dependencies")
    func loadMultiTarget() async throws {
        let fixtureURL = fixturesDirectory().appendingPathComponent("MultiTarget/Package.swift")
        let scanner = PackageScanner(rootDirectory: fixtureURL.deletingLastPathComponent())
        let description = try await scanner.loadPackageDescription(at: fixtureURL)

        #expect(description.name == "MultiTarget")
        #expect(description.products.count == 1)
        #expect(description.products[0].targets.count == 2)
        #expect(description.targets.count == 2)

        let coreTarget = description.targets.first { $0.name == "Core" }
        let featureTarget = description.targets.first { $0.name == "Feature" }

        #expect(coreTarget != nil)
        #expect(featureTarget != nil)
        #expect(featureTarget?.targetDependencies == ["Core"])
    }

    @Test("loads WithDependencies fixture with external dependency")
    func loadWithDependencies() async throws {
        let fixtureURL = fixturesDirectory().appendingPathComponent("WithDependencies/Package.swift")
        let scanner = PackageScanner(rootDirectory: fixtureURL.deletingLastPathComponent())
        let description = try await scanner.loadPackageDescription(at: fixtureURL)

        #expect(description.name == "WithDependencies")
        #expect(description.dependencies?.count == 1)
        #expect(description.dependencies?[0].identity == "swift-argument-parser")
        #expect(description.dependencies?[0].type == "sourceControl")
        #expect(description.targets[0].productDependencies == ["ArgumentParser"])
    }

    @Test("loads WithTestTarget fixture")
    func loadWithTestTarget() async throws {
        let fixtureURL = fixturesDirectory().appendingPathComponent("WithTestTarget/Package.swift")
        let scanner = PackageScanner(rootDirectory: fixtureURL.deletingLastPathComponent())
        let description = try await scanner.loadPackageDescription(at: fixtureURL)

        #expect(description.name == "WithTestTarget")
        #expect(description.products.count == 1)
        #expect(description.targets.count == 2)

        let libTarget = description.targets.first { $0.name == "MyLib" }
        let testTarget = description.targets.first { $0.name == "MyLibTests" }

        #expect(libTarget?.type == "library")
        #expect(testTarget?.type == "test")
        #expect(testTarget?.targetDependencies == ["MyLib"])
    }

    @Test("loads MultiPlatform fixture with multiple platforms")
    func loadMultiPlatform() async throws {
        let fixtureURL = fixturesDirectory().appendingPathComponent("MultiPlatform/Package.swift")
        let scanner = PackageScanner(rootDirectory: fixtureURL.deletingLastPathComponent())
        let description = try await scanner.loadPackageDescription(at: fixtureURL)

        #expect(description.name == "MultiPlatform")
        #expect(description.platforms?.count == 3)

        let platformNames = Set(description.platforms?.map { $0.name } ?? [])
        #expect(platformNames.contains("ios"))
        #expect(platformNames.contains("macos"))
        #expect(platformNames.contains("tvos"))
    }

    @Test("converts BasicLibrary fixture to Tuist project")
    func convertBasicLibrary() async throws {
        let fixtureURL = fixturesDirectory().appendingPathComponent("BasicLibrary/Package.swift")
        let scanner = PackageScanner(rootDirectory: fixtureURL.deletingLastPathComponent())
        let description = try await scanner.loadPackageDescription(at: fixtureURL)

        let converter = PackageConverter(
            bundleIdPrefix: "com.test",
            productType: "staticFramework"
        )

        let project = try converter.convert(
            package: description,
            packagePath: fixtureURL,
            collector: DependencyCollector(),
            allDescriptions: [:]
        )

        #expect(project!.name == "BasicLibrary")
        #expect(project!.targets.count == 1)
        #expect(project!.targets[0].name == "BasicLibrary")
        #expect(project!.targets[0].bundleId == "com.test.BasicLibrary")
        #expect(project!.targets[0].product == .staticFramework)
        #expect(project!.targets[0].destinations == ".iOS")
    }

    @Test("converts MultiTarget fixture preserving dependencies")
    func convertMultiTarget() async throws {
        let fixtureURL = fixturesDirectory().appendingPathComponent("MultiTarget/Package.swift")
        let scanner = PackageScanner(rootDirectory: fixtureURL.deletingLastPathComponent())
        let description = try await scanner.loadPackageDescription(at: fixtureURL)

        let converter = PackageConverter(
            bundleIdPrefix: "com.test",
            productType: "framework"
        )

        let project = try converter.convert(
            package: description,
            packagePath: fixtureURL,
            collector: DependencyCollector(),
            allDescriptions: [:]
        )

        #expect(project!.name == "MultiTarget")
        #expect(project!.targets.count == 2)

        let featureTarget = project!.targets.first { $0.name == "Feature" }
        #expect(featureTarget?.dependencies.count == 1)
        #expect(featureTarget?.dependencies[0] == TuistDependency.target(name: "Core"))
    }

    @Test("converts WithTestTarget fixture with test target product type")
    func convertWithTestTarget() async throws {
        let fixtureURL = fixturesDirectory().appendingPathComponent("WithTestTarget/Package.swift")
        let scanner = PackageScanner(rootDirectory: fixtureURL.deletingLastPathComponent())
        let description = try await scanner.loadPackageDescription(at: fixtureURL)

        let converter = PackageConverter(
            bundleIdPrefix: "com.test",
            productType: "staticFramework"
        )

        let project = try converter.convert(
            package: description,
            packagePath: fixtureURL,
            collector: DependencyCollector(),
            allDescriptions: [:]
        )

        #expect(project!.name == "WithTestTarget")

        let libTarget = project!.targets.first { $0.name == "MyLib" }
        let testTarget = project!.targets.first { $0.name == "MyLibTests" }

        #expect(libTarget?.product == .staticFramework)
        #expect(testTarget?.product == .unitTests)
        #expect(testTarget?.dependencies.contains(.target(name: "MyLib")) == true)
    }

    @Test("converts WithDependencies fixture with external dependencies")
    func convertWithDependencies() async throws {
        let fixtureURL = fixturesDirectory().appendingPathComponent("WithDependencies/Package.swift")
        let scanner = PackageScanner(rootDirectory: fixtureURL.deletingLastPathComponent())
        let description = try await scanner.loadPackageDescription(at: fixtureURL)

        let converter = PackageConverter(
            bundleIdPrefix: "com.test",
            productType: "staticFramework"
        )

        let project = try converter.convert(
            package: description,
            packagePath: fixtureURL,
            collector: DependencyCollector(),
            allDescriptions: [:]
        )

        #expect(project!.name == "WithDependencies")
        #expect(project!.targets[0].dependencies.contains(.external(name: "ArgumentParser")) == true)
    }

    @Test("generates valid Project.swift from BasicLibrary fixture")
    func generateProjectSwift() async throws {
        let fixtureURL = fixturesDirectory().appendingPathComponent("BasicLibrary/Package.swift")
        let scanner = PackageScanner(rootDirectory: fixtureURL.deletingLastPathComponent())
        let description = try await scanner.loadPackageDescription(at: fixtureURL)

        let converter = PackageConverter(
            bundleIdPrefix: "com.test",
            productType: "staticFramework"
        )

        let project = try converter.convert(
            package: description,
            packagePath: fixtureURL,
            collector: DependencyCollector(),
            allDescriptions: [:]
        )

        let writer = ProjectWriter()
        let output = writer.generate(project: project!)

        #expect(output.contains("import ProjectDescription"))
        #expect(output.contains("let project = Project("))
        #expect(output.contains("name: \"BasicLibrary\""))
        #expect(output.contains("name: \"BasicLibrary\""))
        #expect(output.contains("destinations: .iOS"))
        #expect(output.contains("product: .staticFramework"))
        #expect(output.contains("bundleId: \"com.test.BasicLibrary\""))
        #expect(!output.contains(",,"))  // No double commas
    }
}

// MARK: - All-or-Nothing Cache Tests

@Suite("AllOrNothingCache")
struct AllOrNothingCacheTests {

    /// Helper to create a temporary directory with test files
    private func createTempDirectory() throws -> URL {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        return tempDir
    }

    /// Helper to clean up temp directory
    private func cleanupTempDirectory(_ url: URL) {
        try? FileManager.default.removeItem(at: url)
    }

    @Test("needsRegeneration returns true when Project.swift does not exist")
    func needsRegenerationReturnsTrueWhenProjectMissing() throws {
        let tempDir = try createTempDirectory()
        defer { cleanupTempDirectory(tempDir) }

        // Create Package.swift and cache file, but no Project.swift
        let packagePath = tempDir.appendingPathComponent("Package.swift")
        try "// Package".write(to: packagePath, atomically: true, encoding: .utf8)

        let cachePath = tempDir.appendingPathComponent(PackageScanner.cacheFileName)
        try "{}".write(to: cachePath, atomically: true, encoding: .utf8)

        let command = ConvertCommand(
            rootDirectory: tempDir.path,
            bundleIdPrefix: "com.test",
            productType: "staticFramework",
            tuistDir: nil,
            dryRun: false,
            verbose: false,
            force: false
        )

        let needsRegen = command.needsRegeneration(packagePath: packagePath)
        #expect(needsRegen == true)
    }

    @Test("needsRegeneration returns true when cache file does not exist")
    func needsRegenerationReturnsTrueWhenCacheMissing() throws {
        let tempDir = try createTempDirectory()
        defer { cleanupTempDirectory(tempDir) }

        // Create Package.swift and Project.swift, but no cache file
        let packagePath = tempDir.appendingPathComponent("Package.swift")
        try "// Package".write(to: packagePath, atomically: true, encoding: .utf8)

        let projectPath = tempDir.appendingPathComponent("Project.swift")
        try "// Project".write(to: projectPath, atomically: true, encoding: .utf8)

        let command = ConvertCommand(
            rootDirectory: tempDir.path,
            bundleIdPrefix: "com.test",
            productType: "staticFramework",
            tuistDir: nil,
            dryRun: false,
            verbose: false,
            force: false
        )

        let needsRegen = command.needsRegeneration(packagePath: packagePath)
        #expect(needsRegen == true)
    }

    @Test("needsRegeneration returns true when Project.swift is older than cache")
    func needsRegenerationReturnsTrueWhenProjectOlderThanCache() throws {
        let tempDir = try createTempDirectory()
        defer { cleanupTempDirectory(tempDir) }

        // Create Package.swift
        let packagePath = tempDir.appendingPathComponent("Package.swift")
        try "// Package".write(to: packagePath, atomically: true, encoding: .utf8)

        // Create Project.swift first (older)
        let projectPath = tempDir.appendingPathComponent("Project.swift")
        try "// Project".write(to: projectPath, atomically: true, encoding: .utf8)

        Thread.sleep(forTimeInterval: 0.1)

        // Create cache file second (newer)
        let cachePath = tempDir.appendingPathComponent(PackageScanner.cacheFileName)
        try "{}".write(to: cachePath, atomically: true, encoding: .utf8)

        let command = ConvertCommand(
            rootDirectory: tempDir.path,
            bundleIdPrefix: "com.test",
            productType: "staticFramework",
            tuistDir: nil,
            dryRun: false,
            verbose: false,
            force: false
        )

        let needsRegen = command.needsRegeneration(packagePath: packagePath)
        #expect(needsRegen == true)
    }

    @Test("needsRegeneration returns false when Project.swift is newer than cache")
    func needsRegenerationReturnsFalseWhenProjectNewerThanCache() throws {
        let tempDir = try createTempDirectory()
        defer { cleanupTempDirectory(tempDir) }

        // Create Package.swift
        let packagePath = tempDir.appendingPathComponent("Package.swift")
        try "// Package".write(to: packagePath, atomically: true, encoding: .utf8)

        // Create cache file first (older)
        let cachePath = tempDir.appendingPathComponent(PackageScanner.cacheFileName)
        try "{}".write(to: cachePath, atomically: true, encoding: .utf8)

        Thread.sleep(forTimeInterval: 0.1)

        // Create Project.swift second (newer)
        let projectPath = tempDir.appendingPathComponent("Project.swift")
        try "// Project".write(to: projectPath, atomically: true, encoding: .utf8)

        let command = ConvertCommand(
            rootDirectory: tempDir.path,
            bundleIdPrefix: "com.test",
            productType: "staticFramework",
            tuistDir: nil,
            dryRun: false,
            verbose: false,
            force: false
        )

        let needsRegen = command.needsRegeneration(packagePath: packagePath)
        #expect(needsRegen == false)
    }

    @Test("ConvertCommand initializes with force flag")
    func initializesWithForceFlag() {
        let command = ConvertCommand(
            rootDirectory: "/path/to/root",
            bundleIdPrefix: "com.example",
            productType: "staticFramework",
            tuistDir: nil,
            dryRun: false,
            verbose: false,
            force: true
        )

        #expect(command.force == true)
    }

    @Test("ConvertCommand force defaults to false")
    func forceDefaultsToFalse() {
        let command = ConvertCommand(
            rootDirectory: "/path/to/root",
            bundleIdPrefix: "com.example",
            productType: "staticFramework",
            tuistDir: nil,
            dryRun: false,
            verbose: false
        )

        #expect(command.force == false)
    }
}

// MARK: - SwiftSetting Tests

@Suite("SwiftSetting")
struct SwiftSettingTests {
    @Test("SwiftSettingKind enableUpcomingFeature encodes and decodes")
    func enableUpcomingFeatureRoundTrip() throws {
        let setting = SwiftSetting(kind: .enableUpcomingFeature("ExistentialAny"))

        let encoder = JSONEncoder()
        let data = try encoder.encode(setting)
        let decoder = JSONDecoder()
        let decoded = try decoder.decode(SwiftSetting.self, from: data)

        #expect(decoded == setting)
        #expect(decoded.kind == .enableUpcomingFeature("ExistentialAny"))
        #expect(decoded.condition == nil)
    }

    @Test("SwiftSettingKind enableExperimentalFeature encodes and decodes")
    func enableExperimentalFeatureRoundTrip() throws {
        let setting = SwiftSetting(kind: .enableExperimentalFeature("StrictConcurrency"))

        let encoder = JSONEncoder()
        let data = try encoder.encode(setting)
        let decoder = JSONDecoder()
        let decoded = try decoder.decode(SwiftSetting.self, from: data)

        #expect(decoded == setting)
        #expect(decoded.kind == .enableExperimentalFeature("StrictConcurrency"))
    }

    @Test("SwiftSettingKind define encodes and decodes")
    func defineRoundTrip() throws {
        let setting = SwiftSetting(kind: .define("DEBUG_LOGGING"))

        let encoder = JSONEncoder()
        let data = try encoder.encode(setting)
        let decoder = JSONDecoder()
        let decoded = try decoder.decode(SwiftSetting.self, from: data)

        #expect(decoded == setting)
        #expect(decoded.kind == .define("DEBUG_LOGGING"))
    }

    @Test("SwiftSettingKind unsafeFlags encodes and decodes")
    func unsafeFlagsRoundTrip() throws {
        let setting = SwiftSetting(kind: .unsafeFlags(["-Xfrontend", "-warn-long-function-bodies=100"]))

        let encoder = JSONEncoder()
        let data = try encoder.encode(setting)
        let decoder = JSONDecoder()
        let decoded = try decoder.decode(SwiftSetting.self, from: data)

        #expect(decoded == setting)
        if case .unsafeFlags(let flags) = decoded.kind {
            #expect(flags == ["-Xfrontend", "-warn-long-function-bodies=100"])
        } else {
            Issue.record("Expected unsafeFlags kind")
        }
    }

    @Test("SwiftSetting with condition encodes and decodes")
    func settingWithConditionRoundTrip() throws {
        let condition = SwiftSettingCondition(config: "debug", platformNames: ["ios", "macos"])
        let setting = SwiftSetting(kind: .define("DEBUG"), condition: condition)

        let encoder = JSONEncoder()
        let data = try encoder.encode(setting)
        let decoder = JSONDecoder()
        let decoded = try decoder.decode(SwiftSetting.self, from: data)

        #expect(decoded == setting)
        #expect(decoded.condition?.config == "debug")
        #expect(decoded.condition?.platformNames == ["ios", "macos"])
    }

    @Test("SwiftSettingKind equality")
    func kindEquality() {
        let kind1 = SwiftSettingKind.enableUpcomingFeature("ExistentialAny")
        let kind2 = SwiftSettingKind.enableUpcomingFeature("ExistentialAny")
        let kind3 = SwiftSettingKind.enableUpcomingFeature("DifferentFeature")
        let kind4 = SwiftSettingKind.define("ExistentialAny")

        #expect(kind1 == kind2)
        #expect(kind1 != kind3)
        #expect(kind1 != kind4)
    }
}

// MARK: - DumpPackageDescription Tests

@Suite("DumpPackageDescription")
struct DumpPackageDescriptionTests {
    @Test("decodes dump-package JSON with enableUpcomingFeature")
    func decodeEnableUpcomingFeature() throws {
        let json = """
        {
            "name": "TestPackage",
            "targets": [
                {
                    "name": "MyTarget",
                    "settings": [
                        {
                            "kind": {
                                "enableUpcomingFeature": {
                                    "_0": "ExistentialAny"
                                }
                            },
                            "tool": "swift"
                        }
                    ]
                }
            ]
        }
        """

        let data = json.data(using: .utf8)!
        let dump = try JSONDecoder().decode(DumpPackageDescription.self, from: data)

        #expect(dump.name == "TestPackage")
        #expect(dump.targets.count == 1)
        #expect(dump.targets[0].name == "MyTarget")
        #expect(dump.targets[0].settings?.count == 1)

        let setting = dump.targets[0].settings?[0]
        #expect(setting?.tool == "swift")
        #expect(setting?.kind == .enableUpcomingFeature("ExistentialAny"))
    }

    @Test("decodes dump-package JSON with enableExperimentalFeature")
    func decodeEnableExperimentalFeature() throws {
        let json = """
        {
            "name": "TestPackage",
            "targets": [
                {
                    "name": "MyTarget",
                    "settings": [
                        {
                            "kind": {
                                "enableExperimentalFeature": {
                                    "_0": "StrictConcurrency"
                                }
                            },
                            "tool": "swift"
                        }
                    ]
                }
            ]
        }
        """

        let data = json.data(using: .utf8)!
        let dump = try JSONDecoder().decode(DumpPackageDescription.self, from: data)

        let setting = dump.targets[0].settings?[0]
        #expect(setting?.kind == .enableExperimentalFeature("StrictConcurrency"))
    }

    @Test("decodes dump-package JSON with define")
    func decodeDefine() throws {
        let json = """
        {
            "name": "TestPackage",
            "targets": [
                {
                    "name": "MyTarget",
                    "settings": [
                        {
                            "kind": {
                                "define": {
                                    "_0": "DEBUG_LOGGING"
                                }
                            },
                            "tool": "swift"
                        }
                    ]
                }
            ]
        }
        """

        let data = json.data(using: .utf8)!
        let dump = try JSONDecoder().decode(DumpPackageDescription.self, from: data)

        let setting = dump.targets[0].settings?[0]
        #expect(setting?.kind == .define("DEBUG_LOGGING"))
    }

    @Test("decodes dump-package JSON with unsafeFlags")
    func decodeUnsafeFlags() throws {
        let json = """
        {
            "name": "TestPackage",
            "targets": [
                {
                    "name": "MyTarget",
                    "settings": [
                        {
                            "kind": {
                                "unsafeFlags": {
                                    "_0": ["-Xfrontend", "-warn-long-function-bodies=100"]
                                }
                            },
                            "tool": "swift"
                        }
                    ]
                }
            ]
        }
        """

        let data = json.data(using: .utf8)!
        let dump = try JSONDecoder().decode(DumpPackageDescription.self, from: data)

        let setting = dump.targets[0].settings?[0]
        #expect(setting?.kind == .unsafeFlags(["-Xfrontend", "-warn-long-function-bodies=100"]))
    }

    @Test("decodes dump-package JSON with condition")
    func decodeWithCondition() throws {
        let json = """
        {
            "name": "TestPackage",
            "targets": [
                {
                    "name": "MyTarget",
                    "settings": [
                        {
                            "condition": {
                                "config": "debug",
                                "platformNames": ["ios", "macos"]
                            },
                            "kind": {
                                "define": {
                                    "_0": "DEBUG"
                                }
                            },
                            "tool": "swift"
                        }
                    ]
                }
            ]
        }
        """

        let data = json.data(using: .utf8)!
        let dump = try JSONDecoder().decode(DumpPackageDescription.self, from: data)

        let setting = dump.targets[0].settings?[0]
        #expect(setting?.condition?.config == "debug")
        #expect(setting?.condition?.platformNames == ["ios", "macos"])
    }

    @Test("converts DumpSetting to SwiftSetting")
    func convertToSwiftSetting() throws {
        let json = """
        {
            "name": "TestPackage",
            "targets": [
                {
                    "name": "MyTarget",
                    "settings": [
                        {
                            "kind": {
                                "enableUpcomingFeature": {
                                    "_0": "ExistentialAny"
                                }
                            },
                            "tool": "swift"
                        }
                    ]
                }
            ]
        }
        """

        let data = json.data(using: .utf8)!
        let dump = try JSONDecoder().decode(DumpPackageDescription.self, from: data)

        let dumpSetting = dump.targets[0].settings![0]
        let swiftSetting = dumpSetting.toSwiftSetting()

        #expect(swiftSetting != nil)
        #expect(swiftSetting?.kind == .enableUpcomingFeature("ExistentialAny"))
        #expect(swiftSetting?.condition == nil)
    }

    @Test("filters out non-swift tool settings")
    func filtersNonSwiftSettings() throws {
        let json = """
        {
            "name": "TestPackage",
            "targets": [
                {
                    "name": "MyTarget",
                    "settings": [
                        {
                            "kind": {
                                "define": {
                                    "_0": "SOME_DEFINE"
                                }
                            },
                            "tool": "c"
                        }
                    ]
                }
            ]
        }
        """

        let data = json.data(using: .utf8)!
        let dump = try JSONDecoder().decode(DumpPackageDescription.self, from: data)

        let dumpSetting = dump.targets[0].settings![0]
        let swiftSetting = dumpSetting.toSwiftSetting()

        #expect(swiftSetting == nil)
    }

    @Test("decodes multiple settings per target")
    func decodeMultipleSettings() throws {
        let json = """
        {
            "name": "TestPackage",
            "targets": [
                {
                    "name": "MyTarget",
                    "settings": [
                        {
                            "kind": {
                                "enableUpcomingFeature": {
                                    "_0": "ExistentialAny"
                                }
                            },
                            "tool": "swift"
                        },
                        {
                            "kind": {
                                "enableExperimentalFeature": {
                                    "_0": "StrictConcurrency"
                                }
                            },
                            "tool": "swift"
                        },
                        {
                            "kind": {
                                "define": {
                                    "_0": "DEBUG_LOGGING"
                                }
                            },
                            "tool": "swift"
                        }
                    ]
                }
            ]
        }
        """

        let data = json.data(using: .utf8)!
        let dump = try JSONDecoder().decode(DumpPackageDescription.self, from: data)

        #expect(dump.targets[0].settings?.count == 3)

        let swiftSettings = dump.targets[0].settings!.compactMap { $0.toSwiftSetting() }
        #expect(swiftSettings.count == 3)
        #expect(swiftSettings[0].kind == .enableUpcomingFeature("ExistentialAny"))
        #expect(swiftSettings[1].kind == .enableExperimentalFeature("StrictConcurrency"))
        #expect(swiftSettings[2].kind == .define("DEBUG_LOGGING"))
    }
}

// MARK: - ProjectWriter SwiftSettings Tests

@Suite("ProjectWriter SwiftSettings")
struct ProjectWriterSwiftSettingsTests {
    @Test("generates OTHER_SWIFT_FLAGS without settings")
    func generateFlagsWithoutSettings() {
        let target = TuistTarget(
            name: "MyTarget",
            product: .staticFramework,
            bundleId: "com.example.MyTarget",
            sourcesPath: "Sources/MyTarget",
            dependencies: [],
            destinations: ".iOS",
            deploymentTargets: ".iOS(\"15.0\")",
            packageName: "MyPackage",
            swiftSettings: nil
        )

        let writer = ProjectWriter()
        let output = writer.generate(project: TuistProject(
            name: "MyPackage",
            path: "/path/to/package",
            targets: [target]
        ))

        #expect(output.contains("\"OTHER_SWIFT_FLAGS\":"))
        #expect(output.contains("\"-package-name\""))
        #expect(output.contains("\"MyPackage\""))
    }

    @Test("generates OTHER_SWIFT_FLAGS with enableUpcomingFeature")
    func generateFlagsWithUpcomingFeature() {
        let target = TuistTarget(
            name: "MyTarget",
            product: .staticFramework,
            bundleId: "com.example.MyTarget",
            sourcesPath: "Sources/MyTarget",
            dependencies: [],
            destinations: ".iOS",
            deploymentTargets: ".iOS(\"15.0\")",
            packageName: "MyPackage",
            swiftSettings: [
                SwiftSetting(kind: .enableUpcomingFeature("ExistentialAny"))
            ]
        )

        let writer = ProjectWriter()
        let output = writer.generate(project: TuistProject(
            name: "MyPackage",
            path: "/path/to/package",
            targets: [target]
        ))

        #expect(output.contains("\"-enable-upcoming-feature\""))
        #expect(output.contains("\"ExistentialAny\""))
    }

    @Test("generates OTHER_SWIFT_FLAGS with enableExperimentalFeature")
    func generateFlagsWithExperimentalFeature() {
        let target = TuistTarget(
            name: "MyTarget",
            product: .staticFramework,
            bundleId: "com.example.MyTarget",
            sourcesPath: "Sources/MyTarget",
            dependencies: [],
            destinations: ".iOS",
            deploymentTargets: ".iOS(\"15.0\")",
            packageName: "MyPackage",
            swiftSettings: [
                SwiftSetting(kind: .enableExperimentalFeature("StrictConcurrency"))
            ]
        )

        let writer = ProjectWriter()
        let output = writer.generate(project: TuistProject(
            name: "MyPackage",
            path: "/path/to/package",
            targets: [target]
        ))

        #expect(output.contains("\"-enable-experimental-feature\""))
        #expect(output.contains("\"StrictConcurrency\""))
    }

    @Test("generates OTHER_SWIFT_FLAGS with define")
    func generateFlagsWithDefine() {
        let target = TuistTarget(
            name: "MyTarget",
            product: .staticFramework,
            bundleId: "com.example.MyTarget",
            sourcesPath: "Sources/MyTarget",
            dependencies: [],
            destinations: ".iOS",
            deploymentTargets: ".iOS(\"15.0\")",
            packageName: "MyPackage",
            swiftSettings: [
                SwiftSetting(kind: .define("DEBUG_LOGGING"))
            ]
        )

        let writer = ProjectWriter()
        let output = writer.generate(project: TuistProject(
            name: "MyPackage",
            path: "/path/to/package",
            targets: [target]
        ))

        #expect(output.contains("\"-D\""))
        #expect(output.contains("\"DEBUG_LOGGING\""))
    }

    @Test("generates OTHER_SWIFT_FLAGS with unsafeFlags")
    func generateFlagsWithUnsafeFlags() {
        let target = TuistTarget(
            name: "MyTarget",
            product: .staticFramework,
            bundleId: "com.example.MyTarget",
            sourcesPath: "Sources/MyTarget",
            dependencies: [],
            destinations: ".iOS",
            deploymentTargets: ".iOS(\"15.0\")",
            packageName: "MyPackage",
            swiftSettings: [
                SwiftSetting(kind: .unsafeFlags(["-Xfrontend", "-warn-long-function-bodies=100"]))
            ]
        )

        let writer = ProjectWriter()
        let output = writer.generate(project: TuistProject(
            name: "MyPackage",
            path: "/path/to/package",
            targets: [target]
        ))

        #expect(output.contains("\"-Xfrontend\""))
        #expect(output.contains("\"-warn-long-function-bodies=100\""))
    }

    @Test("generates OTHER_SWIFT_FLAGS with multiple settings")
    func generateFlagsWithMultipleSettings() {
        let target = TuistTarget(
            name: "MyTarget",
            product: .staticFramework,
            bundleId: "com.example.MyTarget",
            sourcesPath: "Sources/MyTarget",
            dependencies: [],
            destinations: ".iOS",
            deploymentTargets: ".iOS(\"15.0\")",
            packageName: "MyPackage",
            swiftSettings: [
                SwiftSetting(kind: .enableUpcomingFeature("ExistentialAny")),
                SwiftSetting(kind: .enableExperimentalFeature("StrictConcurrency")),
                SwiftSetting(kind: .define("DEBUG_LOGGING"))
            ]
        )

        let writer = ProjectWriter()
        let output = writer.generate(project: TuistProject(
            name: "MyPackage",
            path: "/path/to/package",
            targets: [target]
        ))

        // Verify all settings are present
        #expect(output.contains("\"-enable-upcoming-feature\""))
        #expect(output.contains("\"ExistentialAny\""))
        #expect(output.contains("\"-enable-experimental-feature\""))
        #expect(output.contains("\"StrictConcurrency\""))
        #expect(output.contains("\"-D\""))
        #expect(output.contains("\"DEBUG_LOGGING\""))

        // Verify package-name is present
        #expect(output.contains("\"-package-name\""))
        #expect(output.contains("\"MyPackage\""))
    }

    @Test("OTHER_SWIFT_FLAGS format is correct array")
    func flagsArrayFormat() {
        let target = TuistTarget(
            name: "MyTarget",
            product: .staticFramework,
            bundleId: "com.example.MyTarget",
            sourcesPath: "Sources/MyTarget",
            dependencies: [],
            destinations: ".iOS",
            deploymentTargets: ".iOS(\"15.0\")",
            packageName: "MyPackage",
            swiftSettings: [
                SwiftSetting(kind: .enableUpcomingFeature("ExistentialAny"))
            ]
        )

        let writer = ProjectWriter()
        let output = writer.generate(project: TuistProject(
            name: "MyPackage",
            path: "/path/to/package",
            targets: [target]
        ))

        // Check the OTHER_SWIFT_FLAGS content
        #expect(output.contains("\"OTHER_SWIFT_FLAGS\":"))
        #expect(output.contains("\"-package-name\""))
        #expect(output.contains("\"-enable-upcoming-feature\""))
        #expect(output.contains("\"ExistentialAny\""))
    }
}

// MARK: - ProjectWriter LinkerFlags Tests

@Suite("ProjectWriter LinkerFlags")
struct ProjectWriterLinkerFlagsTests {
    @Test("generates OTHER_LDFLAGS with -ObjC for test targets")
    func generateLinkerFlagsForTestTarget() {
        let target = TuistTarget(
            name: "MyTests",
            product: .unitTests,
            bundleId: "com.example.MyTests",
            sourcesPath: "Tests/MyTests",
            dependencies: [],
            destinations: ".iOS",
            deploymentTargets: nil,
            packageName: "MyPackage"
        )

        let output = ProjectWriter().generate(project: TuistProject(
            name: "MyPackage",
            path: "/path/to/package",
            targets: [target]
        ))

        #expect(output.contains("\"OTHER_LDFLAGS\":"))
        #expect(output.contains("\"-ObjC\""))
    }

    @Test("does not generate OTHER_LDFLAGS for non-test targets")
    func noLinkerFlagsForNonTestTarget() {
        let target = TuistTarget(
            name: "MyLibrary",
            product: .staticFramework,
            bundleId: "com.example.MyLibrary",
            sourcesPath: "Sources/MyLibrary",
            dependencies: [],
            destinations: ".iOS",
            deploymentTargets: nil,
            packageName: "MyPackage"
        )

        let output = ProjectWriter().generate(project: TuistProject(
            name: "MyPackage",
            path: "/path/to/package",
            targets: [target]
        ))

        #expect(!output.contains("\"OTHER_LDFLAGS\":"))
    }

    @Test("generates OTHER_LDFLAGS only for test target in mixed project")
    func linkerFlagsOnlyForTestTargetInMixedProject() {
        let libraryTarget = TuistTarget(
            name: "MyLibrary",
            product: .staticFramework,
            bundleId: "com.example.MyLibrary",
            sourcesPath: "Sources/MyLibrary",
            dependencies: [],
            destinations: ".iOS",
            deploymentTargets: nil,
            packageName: "MyPackage"
        )
        let testTarget = TuistTarget(
            name: "MyTests",
            product: .unitTests,
            bundleId: "com.example.MyTests",
            sourcesPath: "Tests/MyTests",
            dependencies: [],
            destinations: ".iOS",
            deploymentTargets: nil,
            packageName: "MyPackage"
        )

        let output = ProjectWriter().generate(project: TuistProject(
            name: "MyPackage",
            path: "/path/to/package",
            targets: [libraryTarget, testTarget]
        ))

        // The output should contain OTHER_LDFLAGS exactly once (for the test target)
        let matches = output.components(separatedBy: "\"OTHER_LDFLAGS\":").count - 1
        #expect(matches == 1)
        #expect(output.contains("\"-ObjC\""))
    }
}

// MARK: - TuistPackageValidator Tests

@Suite("TuistPackageValidator")
struct TuistPackageValidatorTests {

    @Test("generates correct dependency line for range requirement")
    func generatesDependencyLineForRange() {
        let validator = TuistPackageValidator()
        let dep = ExternalDependency(
            identity: "swift-argument-parser",
            url: "https://github.com/apple/swift-argument-parser.git",
            requirement: .range(from: "1.0.0", to: "2.0.0")
        )

        let line = validator.generateDependencyLine(for: dep)

        #expect(line == #".package(url: "https://github.com/apple/swift-argument-parser.git", from: "1.0.0")"#)
    }

    @Test("generates correct dependency line for exact requirement")
    func generatesDependencyLineForExact() {
        let validator = TuistPackageValidator()
        let dep = ExternalDependency(
            identity: "alamofire",
            url: "https://github.com/Alamofire/Alamofire.git",
            requirement: .exact("5.6.4")
        )

        let line = validator.generateDependencyLine(for: dep)

        #expect(line == #".package(url: "https://github.com/Alamofire/Alamofire.git", exact: "5.6.4")"#)
    }

    @Test("generates correct dependency line for branch requirement")
    func generatesDependencyLineForBranch() {
        let validator = TuistPackageValidator()
        let dep = ExternalDependency(
            identity: "test-package",
            url: "https://github.com/example/test.git",
            requirement: .branch("main")
        )

        let line = validator.generateDependencyLine(for: dep)

        #expect(line == #".package(url: "https://github.com/example/test.git", branch: "main")"#)
    }

    @Test("generates correct dependency line for revision requirement")
    func generatesDependencyLineForRevision() {
        let validator = TuistPackageValidator()
        let dep = ExternalDependency(
            identity: "test-package",
            url: "https://github.com/example/test.git",
            requirement: .revision("abc123def456")
        )

        let line = validator.generateDependencyLine(for: dep)

        #expect(line == #".package(url: "https://github.com/example/test.git", revision: "abc123def456")"#)
    }

    @Test("returns all dependencies as missing when no Package.swift exists")
    func returnsAllMissingWhenNoPackageSwift() async throws {
        let validator = TuistPackageValidator()
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let deps = [
            ExternalDependency(
                identity: "test",
                url: "https://github.com/example/test.git",
                requirement: .range(from: "1.0.0", to: "2.0.0")
            )
        ]

        let result = await validator.validate(
            dependencies: deps,
            rootDirectory: tempDir,
            customTuistDir: nil
        )

        #expect(result.missingDependencies.count == 1)
        #expect(result.mismatchedDependencies.isEmpty)
    }

    @Test("printWarnings outputs nothing when no issues")
    func printWarningsNoIssues() {
        let validator = TuistPackageValidator()
        let result = TuistPackageValidator.ValidationResult(
            missingDependencies: [],
            mismatchedDependencies: []
        )

        // This should not crash and should output nothing
        validator.printWarnings(result: result)
    }

    @Test("hasIssues returns false when no missing or mismatched dependencies")
    func hasIssuesReturnsFalseWhenEmpty() {
        let result = TuistPackageValidator.ValidationResult(
            missingDependencies: [],
            mismatchedDependencies: []
        )
        #expect(result.hasIssues == false)
    }

    @Test("hasIssues returns true when there are missing dependencies")
    func hasIssuesReturnsTrueWithMissingDeps() {
        let result = TuistPackageValidator.ValidationResult(
            missingDependencies: [
                ExternalDependency(
                    identity: "test",
                    url: "https://github.com/example/test.git",
                    requirement: .exact("1.0.0")
                )
            ],
            mismatchedDependencies: []
        )
        #expect(result.hasIssues == true)
    }

    @Test("hasIssues returns true when there are mismatched dependencies")
    func hasIssuesReturnsTrueWithMismatchedDeps() {
        let required = ExternalDependency(
            identity: "test",
            url: "https://github.com/example/test.git",
            requirement: .exact("2.0.0")
        )
        let existing = ExternalDependency(
            identity: "test",
            url: "https://github.com/example/test.git",
            requirement: .exact("1.0.0")
        )
        let result = TuistPackageValidator.ValidationResult(
            missingDependencies: [],
            mismatchedDependencies: [(required: required, existing: existing)]
        )
        #expect(result.hasIssues == true)
    }

    @Test("ValidationError provides descriptive error message")
    func validationErrorMessage() {
        let error = ConvertCommand.ValidationError.dependencyIssuesFound(missing: 2, mismatched: 1)
        let message = error.errorDescription ?? ""
        #expect(message.contains("2"))
        #expect(message.contains("1"))
    }

    @Test("versionString returns correct value for range")
    func versionStringForRange() {
        let req = ExternalDependency.DependencyRequirement.range(from: "1.0.0", to: "2.0.0")
        #expect(req.versionString == "1.0.0")
    }

    @Test("versionString returns correct value for exact")
    func versionStringForExact() {
        let req = ExternalDependency.DependencyRequirement.exact("5.6.4")
        #expect(req.versionString == "5.6.4")
    }

    @Test("versionString returns correct value for branch")
    func versionStringForBranch() {
        let req = ExternalDependency.DependencyRequirement.branch("main")
        #expect(req.versionString == "main")
    }

    @Test("versionString returns correct value for revision")
    func versionStringForRevision() {
        let req = ExternalDependency.DependencyRequirement.revision("abc123")
        #expect(req.versionString == "abc123")
    }
}

// MARK: - PackageDescriptionLoader Tests

@Suite("PackageDescriptionLoader")
struct PackageDescriptionLoaderTests {

    @Test("cacheFileName is correct")
    func cacheFileNameIsCorrect() {
        #expect(PackageDescriptionLoader.cacheFileName == ".package-description.json")
    }

    @Test("initializes with default values")
    func initializesWithDefaults() {
        let loader = PackageDescriptionLoader()
        #expect(loader.verbose == false)
    }

    @Test("initializes with custom values")
    func initializesWithCustomValues() {
        let loader = PackageDescriptionLoader(verbose: true, timeoutSeconds: 60)
        #expect(loader.verbose == true)
    }

    @Test("loadCachedDescription returns nil when no cache file exists")
    func loadCachedDescriptionReturnsNilWhenNoCacheFile() throws {
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        // Create a Package.swift file but no cache
        let packagePath = tempDir.appendingPathComponent("Package.swift")
        try "// swift-tools-version: 5.9".write(to: packagePath, atomically: true, encoding: .utf8)

        let loader = PackageDescriptionLoader()
        let result = loader.loadCachedDescription(at: packagePath)

        #expect(result == nil)
    }

    @Test("loadCachedDescription returns nil when cache is older than Package.swift")
    func loadCachedDescriptionReturnsNilWhenCacheStale() throws {
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        // Create cache file first (will be older)
        let cacheFile = tempDir.appendingPathComponent(PackageDescriptionLoader.cacheFileName)
        let cacheJSON = """
        {
            "tool_version": "\(toolVersion)",
            "package_description": {
                "name": "TestPackage",
                "path": "/path",
                "products": [],
                "targets": []
            }
        }
        """
        try cacheJSON.write(to: cacheFile, atomically: true, encoding: .utf8)

        // Sleep briefly to ensure different timestamps
        Thread.sleep(forTimeInterval: 0.1)

        // Create Package.swift (will be newer)
        let packagePath = tempDir.appendingPathComponent("Package.swift")
        try "// swift-tools-version: 5.9".write(to: packagePath, atomically: true, encoding: .utf8)

        let loader = PackageDescriptionLoader()
        let result = loader.loadCachedDescription(at: packagePath)

        #expect(result == nil)
    }

    @Test("loadCachedDescription returns cached data when cache is valid")
    func loadCachedDescriptionReturnsDataWhenValid() throws {
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        // Create Package.swift first (will be older)
        let packagePath = tempDir.appendingPathComponent("Package.swift")
        try "// swift-tools-version: 5.9".write(to: packagePath, atomically: true, encoding: .utf8)

        // Sleep briefly to ensure different timestamps
        Thread.sleep(forTimeInterval: 0.1)

        // Create cache file (will be newer)
        let cacheFile = tempDir.appendingPathComponent(PackageDescriptionLoader.cacheFileName)
        let cacheJSON = """
        {
            "tool_version": "\(toolVersion)",
            "package_description": {
                "name": "TestPackage",
                "path": "/path",
                "products": [],
                "targets": []
            }
        }
        """
        try cacheJSON.write(to: cacheFile, atomically: true, encoding: .utf8)

        let loader = PackageDescriptionLoader()
        let result = loader.loadCachedDescription(at: packagePath)

        #expect(result != nil)
        #expect(result?.name == "TestPackage")
    }

    @Test("cacheDescription writes valid JSON")
    func cacheDescriptionWritesValidJSON() throws {
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let packagePath = tempDir.appendingPathComponent("Package.swift")
        try "// swift-tools-version: 5.9".write(to: packagePath, atomically: true, encoding: .utf8)

        let description = PackageDescription(
            name: "CachedPackage",
            manifestDisplayName: nil,
            path: tempDir.path,
            platforms: nil,
            products: [],
            targets: [],
            dependencies: nil,
            toolsVersion: "5.9"
        )

        let loader = PackageDescriptionLoader()
        try loader.cacheDescription(description, at: packagePath)

        // Verify the cache file was created
        let cacheFile = tempDir.appendingPathComponent(PackageDescriptionLoader.cacheFileName)
        #expect(FileManager.default.fileExists(atPath: cacheFile.path))

        // Verify we can read it back as CachedPackageDescription with version
        let data = try Data(contentsOf: cacheFile)
        let decoded = try JSONDecoder().decode(CachedPackageDescription.self, from: data)
        #expect(decoded.version == toolVersion)
        #expect(decoded.packageDescription.name == "CachedPackage")
    }

    @Test("loadCachedDescription returns nil when cache has different tool version")
    func loadCachedDescriptionReturnsNilWhenVersionMismatch() throws {
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        // Create Package.swift first (will be older)
        let packagePath = tempDir.appendingPathComponent("Package.swift")
        try "// swift-tools-version: 5.9".write(to: packagePath, atomically: true, encoding: .utf8)

        // Sleep briefly to ensure different timestamps
        Thread.sleep(forTimeInterval: 0.1)

        // Create cache file with an old tool version
        let cacheFile = tempDir.appendingPathComponent(PackageDescriptionLoader.cacheFileName)
        let cacheJSON = """
        {
            "tool_version": "0.9.0",
            "package_description": {
                "name": "TestPackage",
                "path": "/path",
                "products": [],
                "targets": []
            }
        }
        """
        try cacheJSON.write(to: cacheFile, atomically: true, encoding: .utf8)

        let loader = PackageDescriptionLoader()
        let result = loader.loadCachedDescription(at: packagePath)

        #expect(result == nil)
    }

    @Test("loadCachedDescription returns nil when cache has no tool version (legacy format)")
    func loadCachedDescriptionReturnsNilForLegacyFormat() throws {
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        // Create Package.swift first (will be older)
        let packagePath = tempDir.appendingPathComponent("Package.swift")
        try "// swift-tools-version: 5.9".write(to: packagePath, atomically: true, encoding: .utf8)

        // Sleep briefly to ensure different timestamps
        Thread.sleep(forTimeInterval: 0.1)

        // Create cache file in the old format (no wrapper)
        let cacheFile = tempDir.appendingPathComponent(PackageDescriptionLoader.cacheFileName)
        let cacheJSON = """
        {
            "name": "TestPackage",
            "path": "/path",
            "products": [],
            "targets": []
        }
        """
        try cacheJSON.write(to: cacheFile, atomically: true, encoding: .utf8)

        let loader = PackageDescriptionLoader()
        let result = loader.loadCachedDescription(at: packagePath)

        // Legacy format won't decode as CachedPackageDescription, so cache is invalidated
        #expect(result == nil)
    }

    @Test("waitForProcessWithTimeout completes for process producing large stdout output")
    func largeOutputDoesNotTimeout() async throws {
        let loader = PackageDescriptionLoader(verbose: false, timeoutSeconds: 10)

        // Use a process that produces output larger than the typical 16KB pipe buffer.
        // If pipe reading is byte-by-byte, the process blocks on the full pipe buffer
        // and the timeout fires. Buffered reading avoids this.
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        // Generate ~200KB of output (well above 16KB pipe buffer)
        process.arguments = ["python3", "-c", "print('x' * 200000)"]

        let outputPipe = Pipe()
        process.standardOutput = outputPipe
        process.standardError = Pipe()

        let outputTask = Task {
            try outputPipe.fileHandleForReading.readToEnd() ?? Data()
        }

        try process.run()

        let completed = await loader.waitForProcessWithTimeout(process: process, timeoutSeconds: 10)
        #expect(completed == true)

        let data = try await outputTask.value
        #expect(data.count >= 200_000)
    }

    @Test("LoaderError has correct descriptions")
    func loaderErrorDescriptions() {
        let timeoutError = PackageDescriptionLoader.LoaderError.timeout("/path/to/package", 30)
        #expect(timeoutError.errorDescription?.contains("Timed out") == true)
        #expect(timeoutError.errorDescription?.contains("30") == true)

        let describeError = PackageDescriptionLoader.LoaderError.packageDescribeFailed("/path", "some error")
        #expect(describeError.errorDescription?.contains("Failed to describe") == true)

        let jsonError = PackageDescriptionLoader.LoaderError.jsonDecodingFailed("/path", "decode error")
        #expect(jsonError.errorDescription?.contains("Failed to decode") == true)
    }
}

// MARK: - SupportedPlatform Tests

@Suite("SupportedPlatform")
struct SupportedPlatformTests {
    @Test("initializes from lowercase string")
    func initializesFromLowercase() {
        #expect(SupportedPlatform(argument: "ios") == .iOS)
        #expect(SupportedPlatform(argument: "macos") == .macOS)
        #expect(SupportedPlatform(argument: "tvos") == .tvOS)
        #expect(SupportedPlatform(argument: "watchos") == .watchOS)
        #expect(SupportedPlatform(argument: "visionos") == .visionOS)
    }

    @Test("initializes from uppercase string")
    func initializesFromUppercase() {
        #expect(SupportedPlatform(argument: "IOS") == .iOS)
        #expect(SupportedPlatform(argument: "MACOS") == .macOS)
        #expect(SupportedPlatform(argument: "TVOS") == .tvOS)
        #expect(SupportedPlatform(argument: "WATCHOS") == .watchOS)
        #expect(SupportedPlatform(argument: "VISIONOS") == .visionOS)
    }

    @Test("initializes from mixed case string")
    func initializesFromMixedCase() {
        #expect(SupportedPlatform(argument: "iOS") == .iOS)
        #expect(SupportedPlatform(argument: "MacOS") == .macOS)
        #expect(SupportedPlatform(argument: "TvOs") == .tvOS)
        #expect(SupportedPlatform(argument: "WatchOS") == .watchOS)
        #expect(SupportedPlatform(argument: "VisionOS") == .visionOS)
    }

    @Test("returns nil for invalid platform")
    func returnsNilForInvalid() {
        #expect(SupportedPlatform(argument: "linux") == nil)
        #expect(SupportedPlatform(argument: "android") == nil)
        #expect(SupportedPlatform(argument: "") == nil)
        #expect(SupportedPlatform(argument: "i os") == nil)
    }

    @Test("matches PackageDescription.Platform correctly")
    func matchesPlatform() {
        let iosPlatform = PackageDescription.Platform(name: "ios", version: "15.0")
        let macosPlatform = PackageDescription.Platform(name: "macos", version: "12.0")
        let tvosPlatform = PackageDescription.Platform(name: "tvos", version: "15.0")
        let watchosPlatform = PackageDescription.Platform(name: "watchos", version: "8.0")
        let visionosPlatform = PackageDescription.Platform(name: "visionos", version: "1.0")

        #expect(SupportedPlatform.iOS.matches(iosPlatform) == true)
        #expect(SupportedPlatform.iOS.matches(macosPlatform) == false)

        #expect(SupportedPlatform.macOS.matches(macosPlatform) == true)
        #expect(SupportedPlatform.macOS.matches(iosPlatform) == false)

        #expect(SupportedPlatform.tvOS.matches(tvosPlatform) == true)
        #expect(SupportedPlatform.tvOS.matches(iosPlatform) == false)

        #expect(SupportedPlatform.watchOS.matches(watchosPlatform) == true)
        #expect(SupportedPlatform.watchOS.matches(iosPlatform) == false)

        #expect(SupportedPlatform.visionOS.matches(visionosPlatform) == true)
        #expect(SupportedPlatform.visionOS.matches(iosPlatform) == false)
    }

    @Test("matches is case insensitive for platform name")
    func matchesCaseInsensitive() {
        let uppercasePlatform = PackageDescription.Platform(name: "IOS", version: "15.0")
        let mixedCasePlatform = PackageDescription.Platform(name: "MacOS", version: "12.0")

        #expect(SupportedPlatform.iOS.matches(uppercasePlatform) == true)
        #expect(SupportedPlatform.macOS.matches(mixedCasePlatform) == true)
    }
}

// MARK: - PackageConverter Platform Filtering Tests

@Suite("PackageConverter Platform Filtering")
struct PackageConverterPlatformFilteringTests {
    @Test("converter without filter keeps all platforms")
    func converterWithoutFilterKeepsAll() throws {
        let converter = PackageConverter(
            bundleIdPrefix: "com.test",
            productType: "staticFramework",
            verbose: false,
            platformFilter: nil
        )

        let package = PackageDescription(
            name: "TestPackage",
            manifestDisplayName: nil,
            path: "/test",
            platforms: [
                .init(name: "ios", version: "15.0"),
                .init(name: "macos", version: "12.0"),
            ],
            products: [
                .init(name: "TestLib", targets: ["TestLib"], type: .init(library: ["automatic"], executable: nil))
            ],
            targets: [
                .init(
                    name: "TestLib",
                    c99name: nil,
                    type: "regular",
                    path: "Sources/TestLib",
                    sources: nil,
                    targetDependencies: nil,
                    productDependencies: nil,
                    resources: nil,
                    moduleType: nil,
                    swiftSettings: nil
                )
            ],
            dependencies: nil,
            toolsVersion: "5.9"
        )

        let packagePath = URL(fileURLWithPath: "/test/Package.swift")
        let collector = DependencyCollector()

        let result = try converter.convert(
            package: package,
            packagePath: packagePath,
            collector: collector,
            allDescriptions: [:]
        )

        #expect(result!.targets.first?.destinations.contains(".iOS") == true)
        #expect(result!.targets.first?.destinations.contains(".macOS") == true)
    }

    @Test("converter with single platform filter filters correctly")
    func converterWithSingleFilter() throws {
        let converter = PackageConverter(
            bundleIdPrefix: "com.test",
            productType: "staticFramework",
            verbose: false,
            platformFilter: [.iOS]
        )

        let package = PackageDescription(
            name: "TestPackage",
            manifestDisplayName: nil,
            path: "/test",
            platforms: [
                .init(name: "ios", version: "15.0"),
                .init(name: "macos", version: "12.0"),
            ],
            products: [
                .init(name: "TestLib", targets: ["TestLib"], type: .init(library: ["automatic"], executable: nil))
            ],
            targets: [
                .init(
                    name: "TestLib",
                    c99name: nil,
                    type: "regular",
                    path: "Sources/TestLib",
                    sources: nil,
                    targetDependencies: nil,
                    productDependencies: nil,
                    resources: nil,
                    moduleType: nil,
                    swiftSettings: nil
                )
            ],
            dependencies: nil,
            toolsVersion: "5.9"
        )

        let packagePath = URL(fileURLWithPath: "/test/Package.swift")
        let collector = DependencyCollector()

        let result = try converter.convert(
            package: package,
            packagePath: packagePath,
            collector: collector,
            allDescriptions: [:]
        )

        #expect(result!.targets.first?.destinations == ".iOS")
    }

    @Test("converter with multiple platform filter keeps matching platforms")
    func converterWithMultipleFilter() throws {
        let converter = PackageConverter(
            bundleIdPrefix: "com.test",
            productType: "staticFramework",
            verbose: false,
            platformFilter: [.iOS, .tvOS]
        )

        let package = PackageDescription(
            name: "TestPackage",
            manifestDisplayName: nil,
            path: "/test",
            platforms: [
                .init(name: "ios", version: "15.0"),
                .init(name: "macos", version: "12.0"),
                .init(name: "tvos", version: "15.0"),
            ],
            products: [
                .init(name: "TestLib", targets: ["TestLib"], type: .init(library: ["automatic"], executable: nil))
            ],
            targets: [
                .init(
                    name: "TestLib",
                    c99name: nil,
                    type: "regular",
                    path: "Sources/TestLib",
                    sources: nil,
                    targetDependencies: nil,
                    productDependencies: nil,
                    resources: nil,
                    moduleType: nil,
                    swiftSettings: nil
                )
            ],
            dependencies: nil,
            toolsVersion: "5.9"
        )

        let packagePath = URL(fileURLWithPath: "/test/Package.swift")
        let collector = DependencyCollector()

        let result = try converter.convert(
            package: package,
            packagePath: packagePath,
            collector: collector,
            allDescriptions: [:]
        )

        // Should have iOS and tvOS but not macOS
        #expect(result!.targets.first?.destinations.contains(".iOS") == true)
        #expect(result!.targets.first?.destinations.contains(".tvOS") == true)
        #expect(result!.targets.first?.destinations.contains(".macOS") == false)
    }

    @Test("converter returns nil when no platforms match filter")
    func converterReturnsNilWhenNoMatch() throws {
        let converter = PackageConverter(
            bundleIdPrefix: "com.test",
            productType: "staticFramework",
            verbose: false,
            platformFilter: [.visionOS]
        )

        let package = PackageDescription(
            name: "TestPackage",
            manifestDisplayName: nil,
            path: "/test",
            platforms: [
                .init(name: "ios", version: "15.0"),
                .init(name: "macos", version: "12.0"),
            ],
            products: [
                .init(name: "TestLib", targets: ["TestLib"], type: .init(library: ["automatic"], executable: nil))
            ],
            targets: [
                .init(
                    name: "TestLib",
                    c99name: nil,
                    type: "regular",
                    path: "Sources/TestLib",
                    sources: nil,
                    targetDependencies: nil,
                    productDependencies: nil,
                    resources: nil,
                    moduleType: nil,
                    swiftSettings: nil
                )
            ],
            dependencies: nil,
            toolsVersion: "5.9"
        )

        let packagePath = URL(fileURLWithPath: "/test/Package.swift")
        let collector = DependencyCollector()

        let result = try converter.convert(
            package: package,
            packagePath: packagePath,
            collector: collector,
            allDescriptions: [:]
        )

        #expect(result == nil)
    }

    @Test("converter applies filter to default platforms")
    func converterFiltersDefaultPlatforms() throws {
        let converter = PackageConverter(
            bundleIdPrefix: "com.test",
            productType: "staticFramework",
            verbose: false,
            platformFilter: [.iOS]
        )

        // Package without explicit platforms will use defaults
        let package = PackageDescription(
            name: "TestPackage",
            manifestDisplayName: nil,
            path: "/test",
            platforms: nil,
            products: [
                .init(name: "TestLib", targets: ["TestLib"], type: .init(library: ["automatic"], executable: nil))
            ],
            targets: [
                .init(
                    name: "TestLib",
                    c99name: nil,
                    type: "regular",
                    path: "Sources/TestLib",
                    sources: nil,
                    targetDependencies: nil,
                    productDependencies: nil,
                    resources: nil,
                    moduleType: nil,
                    swiftSettings: nil
                )
            ],
            dependencies: nil,
            toolsVersion: "5.9"
        )

        let packagePath = URL(fileURLWithPath: "/test/Package.swift")
        let collector = DependencyCollector()

        let result = try converter.convert(
            package: package,
            packagePath: packagePath,
            collector: collector,
            allDescriptions: [:]
        )

        #expect(result!.targets.first?.destinations == ".iOS")
    }
}

// MARK: - Swift Language Version Tests

@Suite("SwiftLanguageMode codec")
struct SwiftLanguageModeCodecTests {
    @Test("SwiftSettingKind swiftLanguageMode round-trips through Codable")
    func swiftSettingKindSwiftLanguageModeRoundtrips() throws {
        let setting = SwiftSetting(kind: .swiftLanguageMode("6"))
        let encoder = JSONEncoder()
        let data = try encoder.encode(setting)
        let decoded = try JSONDecoder().decode(SwiftSetting.self, from: data)
        #expect(decoded.kind == .swiftLanguageMode("6"))
    }

    @Test("DumpSettingKind decodes swiftLanguageMode from dump-package JSON")
    func dumpSettingKindDecodesSwiftLanguageMode() throws {
        let json = """
        {
            "kind": { "swiftLanguageMode": { "_0": "6" } },
            "tool": "swift"
        }
        """
        let setting = try JSONDecoder().decode(DumpSetting.self, from: json.data(using: .utf8)!)
        guard let converted = setting.toSwiftSetting() else {
            Issue.record("expected non-nil SwiftSetting")
            return
        }
        #expect(converted.kind == .swiftLanguageMode("6"))
    }
}

@Suite("PackageConverter swift language version")
struct PackageConverterSwiftLanguageVersionTests {
    private static let converter = PackageConverter(
        bundleIdPrefix: "com.example",
        productType: "staticFramework"
    )

    private static func decode(_ json: String) throws -> PackageDescription {
        try JSONDecoder().decode(PackageDescription.self, from: json.data(using: .utf8)!)
    }

    @Test("tools_version 6.0 yields SWIFT_VERSION 6 on every target")
    func toolsVersion6() throws {
        let package = try Self.decode("""
        {
            "name": "P",
            "path": "/p",
            "platforms": [{"name": "ios", "version": "16.0"}],
            "products": [],
            "targets": [
                {"name": "Lib", "type": "library", "path": "Sources/Lib"}
            ],
            "tools_version": "6.0"
        }
        """)
        let project = try Self.converter.convert(
            package: package,
            packagePath: URL(fileURLWithPath: "/p/Package.swift"),
            collector: DependencyCollector(),
            allDescriptions: [:]
        )
        #expect(project?.targets.first?.swiftVersion == "6")
    }

    @Test("tools_version 5.9 yields SWIFT_VERSION 5")
    func toolsVersion5() throws {
        let package = try Self.decode("""
        {
            "name": "P",
            "path": "/p",
            "platforms": [{"name": "ios", "version": "15.0"}],
            "products": [],
            "targets": [
                {"name": "Lib", "type": "library", "path": "Sources/Lib"}
            ],
            "tools_version": "5.9"
        }
        """)
        let project = try Self.converter.convert(
            package: package,
            packagePath: URL(fileURLWithPath: "/p/Package.swift"),
            collector: DependencyCollector(),
            allDescriptions: [:]
        )
        #expect(project?.targets.first?.swiftVersion == "5")
    }

    @Test("swift_languages_versions takes max and overrides tools_version")
    func declaredLanguageVersionsWins() throws {
        // tools_version says 6, but declared list says ["4","5"] — declared wins.
        let package = try Self.decode("""
        {
            "name": "P",
            "path": "/p",
            "platforms": [{"name": "ios", "version": "15.0"}],
            "products": [],
            "targets": [
                {"name": "Lib", "type": "library", "path": "Sources/Lib"}
            ],
            "tools_version": "6.0",
            "swift_languages_versions": ["4", "5"]
        }
        """)
        let project = try Self.converter.convert(
            package: package,
            packagePath: URL(fileURLWithPath: "/p/Package.swift"),
            collector: DependencyCollector(),
            allDescriptions: [:]
        )
        #expect(project?.targets.first?.swiftVersion == "5")
    }

    @Test("per-target .swiftLanguageMode overrides package default")
    func perTargetOverride() throws {
        // Package default would be 5; one target pins itself to 6.
        let package = try Self.decode("""
        {
            "name": "P",
            "path": "/p",
            "platforms": [{"name": "ios", "version": "15.0"}],
            "products": [],
            "targets": [
                {
                    "name": "Lib",
                    "type": "library",
                    "path": "Sources/Lib",
                    "swiftSettings": [
                        {"kind": {"type": "swiftLanguageMode", "value": "6"}}
                    ]
                },
                {"name": "OtherLib", "type": "library", "path": "Sources/OtherLib"}
            ],
            "tools_version": "5.9"
        }
        """)
        let project = try Self.converter.convert(
            package: package,
            packagePath: URL(fileURLWithPath: "/p/Package.swift"),
            collector: DependencyCollector(),
            allDescriptions: [:]
        )
        let lib = project?.targets.first { $0.name == "Lib" }
        let other = project?.targets.first { $0.name == "OtherLib" }
        #expect(lib?.swiftVersion == "6")
        #expect(other?.swiftVersion == "5")
    }

    @Test(".swiftLanguageMode is consumed, not emitted as a Swift flag")
    func swiftLanguageModeIsConsumed() throws {
        let package = try Self.decode("""
        {
            "name": "P",
            "path": "/p",
            "platforms": [{"name": "ios", "version": "15.0"}],
            "products": [],
            "targets": [
                {
                    "name": "Lib",
                    "type": "library",
                    "path": "Sources/Lib",
                    "swiftSettings": [
                        {"kind": {"type": "swiftLanguageMode", "value": "6"}},
                        {"kind": {"type": "enableUpcomingFeature", "value": "ExistentialAny"}}
                    ]
                }
            ],
            "tools_version": "6.0"
        }
        """)
        let project = try Self.converter.convert(
            package: package,
            packagePath: URL(fileURLWithPath: "/p/Package.swift"),
            collector: DependencyCollector(),
            allDescriptions: [:]
        )
        let target = project?.targets.first
        let remaining = target?.swiftSettings ?? []
        // The swiftLanguageMode setting was stripped; only the upcoming-feature remains.
        #expect(remaining.count == 1)
        #expect(remaining.first?.kind == .enableUpcomingFeature("ExistentialAny"))
        #expect(target?.swiftVersion == "6")
    }

    @Test("no tools_version and no language versions yields nil swiftVersion")
    func nilWhenAbsent() throws {
        let package = try Self.decode("""
        {
            "name": "P",
            "path": "/p",
            "platforms": [{"name": "ios", "version": "15.0"}],
            "products": [],
            "targets": [
                {"name": "Lib", "type": "library", "path": "Sources/Lib"}
            ]
        }
        """)
        let project = try Self.converter.convert(
            package: package,
            packagePath: URL(fileURLWithPath: "/p/Package.swift"),
            collector: DependencyCollector(),
            allDescriptions: [:]
        )
        #expect(project?.targets.first?.swiftVersion == nil)
    }

    @Test("swift_languages_versions max comparison is numeric (10 > 9, not lexicographic)")
    func numericVersionComparison() {
        let v = PackageConverter.packageDefaultSwiftVersion(for: PackageDescription(
            name: "P",
            manifestDisplayName: nil,
            path: "/p",
            platforms: nil,
            products: [],
            targets: [],
            dependencies: nil,
            toolsVersion: nil,
            swiftLanguagesVersions: ["9", "10"]
        ))
        #expect(v == "10")
    }
}

@Suite("ProjectWriter SWIFT_VERSION")
struct ProjectWriterSwiftVersionTests {
    private static func target(swiftVersion: String?) -> TuistTarget {
        TuistTarget(
            name: "MyTarget",
            product: .staticFramework,
            bundleId: "com.example.MyTarget",
            sourcesPath: "Sources/MyTarget",
            dependencies: [],
            destinations: ".iOS",
            deploymentTargets: ".iOS(\"15.0\")",
            packageName: "MyPackage",
            swiftSettings: nil,
            swiftVersion: swiftVersion
        )
    }

    @Test("emits SWIFT_VERSION when swiftVersion is set")
    func emitsWhenSet() {
        let output = ProjectWriter().generate(project: TuistProject(
            name: "MyPackage",
            path: "/p",
            targets: [Self.target(swiftVersion: "6")]
        ))
        #expect(output.contains("\"SWIFT_VERSION\": \"6\""))
    }

    @Test("omits SWIFT_VERSION when swiftVersion is nil")
    func omitsWhenNil() {
        let output = ProjectWriter().generate(project: TuistProject(
            name: "MyPackage",
            path: "/p",
            targets: [Self.target(swiftVersion: nil)]
        ))
        #expect(!output.contains("\"SWIFT_VERSION\""))
    }
}
