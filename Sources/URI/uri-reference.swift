import Primitives

public extension URI {
    /// `URI-reference = URI / relative-ref` (§4.1): a URI, or a reference to be
    /// resolved against a base (`../a`, `/a?b`, `//host/a`, `#top`, ``).
    struct Reference: CodableInvariant, Sendable, Hashable, CustomStringConvertible {
        public typealias Raw = String

        let parts: URIParts

        public init(
            _ raw: String
        ) throws(URIError) {
            self.parts = try URIParts.parse(raw)
        }

        public init(
            scheme: Scheme? = nil,
            authority: Authority? = nil,
            path: Path = .empty,
            query: Query? = nil,
            fragment: Fragment? = nil
        ) throws(URIError) {
            let parts = URIParts(
                scheme: scheme,
                authority: authority,
                path: path,
                query: query,
                fragment: fragment
            )

            try parts.checkPathForm()

            self.parts = parts
        }

        init(
            unchecked parts: URIParts
        ) {
            self.parts = parts
        }

        public var scheme: Scheme? {
            parts.scheme
        }

        public var authority: Authority? {
            parts.authority
        }

        public var path: Path {
            parts.path
        }

        public var query: Query? {
            parts.query
        }

        public var fragment: Fragment? {
            parts.fragment
        }

        /// The URI when this reference has a scheme.
        public var uri: URI? {
            guard parts.scheme != nil else {
                return nil
            }

            return URI(
                unchecked: parts
            )
        }

        /// No scheme, no authority, no path, no query: only `#fragment` or nothing.
        public var isSameDocument: Bool {
            parts.scheme == nil
                && parts.authority == nil
                && parts.path.isEmpty
                && parts.query == nil
        }

        /// §5.2: the URI this reference names when read against `base`.
        public func resolved(
            against base: URI
        ) -> URI {
            URI(
                unchecked: parts.resolved(
                    against: base.parts
                )
            )
        }

        public var raw: String {
            parts.rendered
        }

        public var description: String {
            raw
        }
    }
}

public extension URI.Reference {
    func withQuery(
        _ query: URI.Query?
    ) -> Self {
        var parts = parts
        parts.query = query
        return Self(unchecked: parts)
    }

    func withFragment(
        _ fragment: URI.Fragment?
    ) -> Self {
        var parts = parts
        parts.fragment = fragment
        return Self(unchecked: parts)
    }
}
