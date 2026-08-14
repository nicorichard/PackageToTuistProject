import Foundation

/// A build setting supplied on the command line as `KEY=VALUE`, following xcodebuild's
/// `buildsetting=value` arguments.
struct BuildSetting: Equatable {
    /// Setting name, including any condition: `SWIFT_VERSION`, `EXCLUDED_ARCHS[sdk=iphonesimulator*]`
    let key: String
    let value: String

    enum ParseError: LocalizedError, Equatable {
        case notAnAssignment(String)
        case invalidName(String)

        var errorDescription: String? {
            switch self {
            case .notAnAssignment(let argument):
                return """
                Unrecognized argument '\(argument)'. Build settings are written as KEY=VALUE, \
                for example EXCLUDED_ARCHS[sdk=iphonesimulator*]=x86_64
                """
            case .invalidName(let key):
                return """
                Invalid build setting name '\(key)'. Names start with a letter or underscore and \
                may carry a trailing [condition]
                """
            }
        }
    }

    static func parse(_ arguments: [String]) throws -> [BuildSetting] {
        try arguments.map { try parse($0) }
    }

    static func parse(_ argument: String) throws -> BuildSetting {
        guard let assignment = assignmentIndex(in: argument) else {
            throw ParseError.notAnAssignment(argument)
        }

        let key = String(argument[argument.startIndex..<assignment])
        guard isValidKey(key) else {
            throw ParseError.invalidName(key)
        }

        return BuildSetting(key: key, value: String(argument[argument.index(after: assignment)...]))
    }

    /// Index of the first `=` outside a condition, so the `=` in `[sdk=iphonesimulator*]`
    /// stays part of the key.
    private static func assignmentIndex(in argument: String) -> String.Index? {
        var depth = 0
        for index in argument.indices {
            switch argument[index] {
            case "[": depth += 1
            case "]": depth -= 1
            case "=" where depth == 0: return index
            default: break
            }
        }
        return nil
    }

    private static func isValidKey(_ key: String) -> Bool {
        let name = key.prefix { $0 != "[" }
        guard let first = name.first, first.isASCII, first.isLetter || first == "_" else { return false }
        guard name.allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "_") }) else { return false }

        let condition = key.dropFirst(name.count)
        return condition.isEmpty || (condition.hasPrefix("[") && condition.hasSuffix("]") && condition.count > 2)
    }
}
