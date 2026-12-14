import Foundation
import Primitives

public extension URI {
    /// A web origin: `http` or `https`, a host and an optional port, nothing else.
    ///
    /// Construction trims surrounding whitespace, lowercases the host and drops
    /// the scheme's default port (`https://a:443` is `https://a`). A path of
    /// `/` is accepted and dropped; any other path, a query, a fragment or user
    /// info is rejected.
    struct Origin: CodableInvariant, Sendable, Hashable, CustomStringConvertible {
        public typealias Raw = String

        public static let schemes: [Scheme] = [
            .http,
            .https,
        ]

        public let scheme: Scheme
        public let host: Host
        public let port: Port?

        public init(
            _ raw: String
        ) throws(URIError) {
            let trimmed = raw.trimmingCharacters(
                in: .whitespacesAndNewlines
            )

            try self.init(
                URI(trimmed)
            )
        }

        public init(
            _ uri: URI
        ) throws(URIError) {
            guard Self.schemes.contains(uri.scheme) else {
                throw .unexpectedScheme(
                    found: uri.scheme.raw,
                    expected: Self.schemes.map(\.raw)
                )
            }

            guard let authority = uri.authority,
                  !authority.host.isEmpty
            else {
                throw .missingHost(uri.raw)
            }

            if authority.userInfo != nil {
                throw .unexpectedComponent("user info", in: uri.raw)
            }

            if !uri.path.isEmpty && uri.path != .root {
                throw .unexpectedComponent("path", in: uri.raw)
            }

            if uri.query != nil {
                throw .unexpectedComponent("query", in: uri.raw)
            }

            if uri.fragment != nil {
                throw .unexpectedComponent("fragment", in: uri.raw)
            }

            self.init(
                checkedScheme: uri.scheme,
                host: authority.host,
                port: authority.port
            )
        }

        public init(
            scheme: Scheme = .https,
            host: String,
            port: Int? = nil
        ) throws(URIError) {
            guard Self.schemes.contains(scheme) else {
                throw .unexpectedScheme(
                    found: scheme.raw,
                    expected: Self.schemes.map(\.raw)
                )
            }

            let host = host.trimmingCharacters(
                in: .whitespacesAndNewlines
            )

            guard !host.isEmpty else {
                throw .missingHost(host)
            }

            var checkedPort: Port?

            if let port {
                checkedPort = try Port(port)
            }

            self.init(
                checkedScheme: scheme,
                host: try Host(host),
                port: checkedPort
            )
        }

        private init(
            checkedScheme scheme: Scheme,
            host: Host,
            port: Port?
        ) {
            self.scheme = scheme
            self.host = host.normalized()
            self.port = port == scheme.defaultPort ? nil : port
        }

        /// An `https` origin from a host value; cannot fail.
        public static func https(
            host: Host,
            port: Port? = nil
        ) -> Self {
            .init(
                checkedScheme: .https,
                host: host,
                port: port
            )
        }

        /// An `http` origin from a host value; cannot fail.
        public static func http(
            host: Host,
            port: Port? = nil
        ) -> Self {
            .init(
                checkedScheme: .http,
                host: host,
                port: port
            )
        }

        public static func http(
            _ host: String,
            port: Int? = nil
        ) throws(URIError) -> Self {
            try .init(
                scheme: .http,
                host: host,
                port: port
            )
        }

        public static func https(
            _ host: String,
            port: Int? = nil
        ) throws(URIError) -> Self {
            try .init(
                scheme: .https,
                host: host,
                port: port
            )
        }

        /// The origin as a URI with an empty path (`https://example.com`).
        public var uri: URI {
            URI(
                unchecked: URIParts(
                    scheme: scheme,
                    authority: Authority(
                        host: host,
                        port: port
                    ),
                    path: .empty,
                    query: nil,
                    fragment: nil
                )
            )
        }

        /// A URI on this origin. A relative path is read from the root
        /// (`a/b` gives `/a/b`), the only reading a path on an origin has.
        public func uri(
            path: Path,
            query: Query? = nil,
            fragment: Fragment? = nil
        ) -> URI {
            let rooted = path.isEmpty || path.isAbsolute
                ? path
                : Path(unchecked: "/" + path.raw)

            return URI(
                unchecked: URIParts(
                    scheme: scheme,
                    authority: Authority(
                        host: host,
                        port: port
                    ),
                    path: rooted,
                    query: query,
                    fragment: fragment
                )
            )
        }

        public var raw: String {
            uri.raw
        }

        public var description: String {
            raw
        }
    }
}
