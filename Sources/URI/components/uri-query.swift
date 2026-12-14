import Primitives

public extension URI {
    /// `query = *( pchar / "/" / "?" )` (§3.4), kept exactly as written.
    ///
    /// RFC 3986 gives the query no structure. `items` reads it as
    /// `application/x-www-form-urlencoded` pairs (`&`-separated, `+` as space);
    /// the raw text stays the source of truth.
    struct Query: CodableInvariant, Sendable, Hashable, CustomStringConvertible {
        public typealias Raw = String

        public struct Item: Sendable, Hashable, Codable {
            public var name: String
            public var value: String?

            public init(
                name: String,
                value: String? = nil
            ) {
                self.name = name
                self.value = value
            }
        }

        public let raw: String

        public init(
            _ raw: String
        ) throws(URIError) {
            guard URIGrammar.conforms(
                raw,
                allowing: URIGrammar.isQueryCharacter
            ) else {
                throw .invalidQuery(raw)
            }

            self.raw = raw
        }

        /// Encodes items as `name=value` pairs joined by `&`. Spaces become `%20`.
        public init(
            items: [Item]
        ) {
            self.raw = items.map { item in
                let name = Self.encodeItemPart(item.name)

                guard let value = item.value else {
                    return name
                }

                return name + "=" + Self.encodeItemPart(value)
            }
            .joined(separator: "&")
        }

        init(
            unchecked raw: String
        ) {
            self.raw = raw
        }

        public var items: [Item] {
            guard !raw.isEmpty else {
                return []
            }

            return raw.split(
                separator: "&",
                omittingEmptySubsequences: true
            ).map { pair in
                let parts = pair.split(
                    separator: "=",
                    maxSplits: 1,
                    omittingEmptySubsequences: false
                )

                return Item(
                    name: URIGrammar.decode(parts[0], plusAsSpace: true),
                    value: parts.count > 1
                        ? URIGrammar.decode(parts[1], plusAsSpace: true)
                        : nil
                )
            }
        }

        /// The decoded value of the first item named `name`.
        public subscript(
            name: String
        ) -> String? {
            items.first {
                $0.name == name
            }?.value
        }

        public var description: String {
            raw
        }

        private static func encodeItemPart(
            _ text: String
        ) -> String {
            URIGrammar.encode(
                text,
                allowing: {
                    URIGrammar.isQueryCharacter($0)
                        && $0 != UInt8(ascii: "&")
                        && $0 != UInt8(ascii: "=")
                        && $0 != UInt8(ascii: "+")
                }
            )
        }
    }

    /// `fragment = *( pchar / "/" / "?" )` (§3.5), kept exactly as written.
    struct Fragment: CodableInvariant, Sendable, Hashable, CustomStringConvertible {
        public typealias Raw = String

        public let raw: String

        public init(
            _ raw: String
        ) throws(URIError) {
            guard URIGrammar.conforms(
                raw,
                allowing: URIGrammar.isQueryCharacter
            ) else {
                throw .invalidFragment(raw)
            }

            self.raw = raw
        }

        /// Encodes a decoded value.
        public init(
            value: String
        ) {
            self.raw = URIGrammar.encode(
                value,
                allowing: URIGrammar.isQueryCharacter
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
