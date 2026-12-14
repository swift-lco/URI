import Foundation

/// Why text or parts did not form a URI. Each case carries the offending input.
public enum URIError: Error, LocalizedError, Sendable, Equatable {
    case missingScheme(String)
    case invalidScheme(String)
    case invalidUserInfo(String)
    case invalidHost(String)
    case invalidPort(String)
    case invalidPath(String)
    case invalidSegment(String)
    case invalidQuery(String)
    case invalidFragment(String)

    /// With an authority, the path must be empty or begin with `/` (§3.3).
    case pathMustBeAbsoluteWithAuthority(String)

    /// Without an authority, the path cannot begin with `//` (§3.3).
    case pathStartsWithDoubleSlash(String)

    /// A relative reference's first segment cannot contain `:` (`path-noscheme`, §4.2).
    case colonInFirstSegment(String)

    /// A typed view (`URI.Origin`, `URI.File`) got a scheme it does not take.
    case unexpectedScheme(
        found: String,
        expected: [String]
    )

    /// A typed view needs a host and got none.
    case missingHost(String)

    /// A typed view got a component it does not allow (`"path"`, `"query"`, …).
    case unexpectedComponent(
        String,
        in: String
    )

    /// Foundation's `URL` did not accept a URI this library considers valid.
    case foundationRejected(String)

    public var errorDescription: String? {
        switch self {
        case .missingScheme(let value):
            return "URI has no scheme: \(value)"

        case .invalidScheme(let value):
            return "Invalid URI scheme: \(value)"

        case .invalidUserInfo(let value):
            return "Invalid URI user info: \(value)"

        case .invalidHost(let value):
            return "Invalid URI host: \(value)"

        case .invalidPort(let value):
            return "Invalid URI port: \(value)"

        case .invalidPath(let value):
            return "Invalid URI path: \(value)"

        case .invalidSegment(let value):
            return "Invalid URI path segment: \(value)"

        case .invalidQuery(let value):
            return "Invalid URI query: \(value)"

        case .invalidFragment(let value):
            return "Invalid URI fragment: \(value)"

        case .pathMustBeAbsoluteWithAuthority(let value):
            return "A URI with an authority needs an empty path or one starting with '/': \(value)"

        case .pathStartsWithDoubleSlash(let value):
            return "A URI path without an authority cannot start with '//': \(value)"

        case .colonInFirstSegment(let value):
            return "The first segment of a relative reference cannot contain ':': \(value)"

        case .unexpectedScheme(let found, let expected):
            return "URI scheme '\(found)' is not one of: \(expected.joined(separator: ", "))"

        case .missingHost(let value):
            return "URI needs a host: \(value)"

        case .unexpectedComponent(let component, let value):
            return "URI must not have a \(component): \(value)"

        case .foundationRejected(let value):
            return "Foundation URL did not accept the URI: \(value)"
        }
    }
}
