import Primitives

public extension URI {
    /// `path = *( pchar / "/" )`, kept exactly as written (§3.3).
    ///
    /// Unlike a normalized filesystem path, empty segments are kept, so a
    /// trailing slash is an empty last segment, and percent-encoding is kept
    /// as written. Which of the §3.3 path forms is legal depends on the
    /// surrounding URI, which checks it.
    struct Path: CodableInvariant, Sendable, Hashable, CustomStringConvertible {
        public typealias Raw = String

        public let raw: String

        public init(
            _ raw: String
        ) throws(URIError) {
            guard URIGrammar.conforms(
                raw,
                allowing: {
                    URIGrammar.isPathCharacter($0) || $0 == UInt8(ascii: "/")
                }
            ) else {
                throw .invalidPath(raw)
            }

            self.raw = raw
        }

        /// Joins segments with `/`, with a leading `/` when `absolute`.
        ///
        /// Throws when the result would read differently: a relative path
        /// whose first segment is empty would render as an absolute one.
        public init(
            segments: [Segment],
            absolute: Bool
        ) throws(URIError) {
            let joined = segments
                .map(\.raw)
                .joined(separator: "/")

            if !absolute, segments.count > 1, segments.first?.raw.isEmpty == true {
                throw .invalidPath(joined)
            }

            self.raw = absolute ? "/" + joined : joined
        }

        init(
            unchecked raw: String
        ) {
            self.raw = raw
        }

        public static let empty = Self(unchecked: "")
        public static let root = Self(unchecked: "/")

        public var isEmpty: Bool {
            raw.isEmpty
        }

        public var isAbsolute: Bool {
            raw.hasPrefix("/")
        }

        public var hasTrailingSlash: Bool {
            raw.hasSuffix("/")
        }

        /// The segments between slashes; `/` is one empty segment, `` none.
        public var segments: [Segment] {
            guard !raw.isEmpty else {
                return []
            }

            let body = isAbsolute ? raw.dropFirst() : Substring(raw)

            return body.split(
                separator: "/",
                omittingEmptySubsequences: false
            ).map {
                Segment(
                    unchecked: String($0)
                )
            }
        }

        /// Adds a segment after the last slash, or after a new one.
        public func appending(
            _ segment: Segment
        ) -> Self {
            if raw.isEmpty || raw.hasSuffix("/") {
                return .init(unchecked: raw + segment.raw)
            }

            return .init(unchecked: raw + "/" + segment.raw)
        }

        /// Adds a segment from its decoded value; `/` in the value is encoded.
        public func appending(
            value: String
        ) -> Self {
            appending(
                Segment(value: value)
            )
        }

        public var description: String {
            raw
        }
    }
}

public extension URI.Path {
    /// `segment = *pchar`: the text between two slashes.
    struct Segment: CodableInvariant, Sendable, Hashable, CustomStringConvertible {
        public typealias Raw = String

        public let raw: String

        public init(
            _ raw: String
        ) throws(URIError) {
            guard URIGrammar.conforms(
                raw,
                allowing: URIGrammar.isPathCharacter
            ) else {
                throw .invalidSegment(raw)
            }

            self.raw = raw
        }

        /// Encodes a decoded value; a `/` in it becomes `%2F`, never a separator.
        public init(
            value: String
        ) {
            self.raw = URIGrammar.encode(
                value,
                allowing: URIGrammar.isPathCharacter
            )
        }

        init(
            unchecked raw: String
        ) {
            self.raw = raw
        }

        public var value: String {
            URIGrammar.decode(raw)
        }

        public var description: String {
            raw
        }
    }
}

extension URI.Path {
    /// `remove_dot_segments` of §5.2.4.
    func removingDotSegments() -> Self {
        var input = Substring(raw)
        var output = ""

        func removeLastOutputSegment() {
            if let slash = output.lastIndex(of: "/") {
                output.removeSubrange(slash...)
            } else {
                output = ""
            }
        }

        while !input.isEmpty {
            if input.hasPrefix("../") {
                input = input.dropFirst(3)
            } else if input.hasPrefix("./") {
                input = input.dropFirst(2)
            } else if input.hasPrefix("/./") {
                input = Substring("/" + input.dropFirst(3))
            } else if input == "/." {
                input = "/"
            } else if input.hasPrefix("/../") {
                input = Substring("/" + input.dropFirst(4))
                removeLastOutputSegment()
            } else if input == "/.." {
                input = "/"
                removeLastOutputSegment()
            } else if input == "." || input == ".." {
                input = ""
            } else {
                let searchStart = input.hasPrefix("/")
                    ? input.index(after: input.startIndex)
                    : input.startIndex
                let end = input[searchStart...].firstIndex(of: "/") ?? input.endIndex

                output += input[..<end]
                input = input[end...]
            }
        }

        return .init(unchecked: output)
    }

    /// `merge` of §5.2.3.
    static func merging(
        base: URI.Path,
        baseHasAuthority: Bool,
        reference: URI.Path
    ) -> Self {
        if baseHasAuthority && base.isEmpty {
            return .init(unchecked: "/" + reference.raw)
        }

        guard let slash = base.raw.lastIndex(of: "/") else {
            return reference
        }

        return .init(
            unchecked: String(base.raw[...slash]) + reference.raw
        )
    }
}
