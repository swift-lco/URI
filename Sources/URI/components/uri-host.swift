import Primitives

public extension URI {
    /// `host = IP-literal / IPv4address / reg-name` (§3.2.2).
    ///
    /// `raw` is the host as written, with the brackets of an IP literal.
    /// IPvFuture and IPv6 zone identifiers (RFC 6874) are rejected.
    struct Host: CodableInvariant, Sendable, Hashable, CustomStringConvertible {
        public typealias Raw = String

        public enum Kind: String, Sendable, Hashable, Codable {
            case name
            case ipv4
            case ipv6
        }

        public let raw: String
        public let kind: Kind

        public init(
            _ raw: String
        ) throws(URIError) {
            if raw.hasPrefix("[") {
                guard raw.hasSuffix("]"),
                      raw.count >= 2,
                      Self.isIPv6(raw.dropFirst().dropLast())
                else {
                    throw .invalidHost(raw)
                }

                self.raw = raw
                self.kind = .ipv6
                return
            }

            if Self.isIPv4(Substring(raw)) {
                self.raw = raw
                self.kind = .ipv4
                return
            }

            guard URIGrammar.conforms(
                raw,
                allowing: URIGrammar.isRegisteredNameCharacter
            ) else {
                throw .invalidHost(raw)
            }

            self.raw = raw
            self.kind = .name
        }

        private init(
            unchecked raw: String,
            kind: Kind
        ) {
            self.raw = raw
            self.kind = kind
        }

        /// A registered name (`example.com`), encoding what reg-name does not allow.
        public static func name(
            _ value: String
        ) -> Self {
            let encoded = URIGrammar.encode(
                value,
                allowing: URIGrammar.isRegisteredNameCharacter
            )

            if isIPv4(Substring(encoded)) {
                return .init(
                    unchecked: encoded,
                    kind: .ipv4
                )
            }

            return .init(
                unchecked: encoded,
                kind: .name
            )
        }

        /// An IPv6 address without brackets (`::1`).
        public static func ipv6(
            _ address: String
        ) throws(URIError) -> Self {
            try .init("[" + address + "]")
        }

        public var isEmpty: Bool {
            raw.isEmpty
        }

        /// The decoded name, or the address without brackets.
        public var value: String {
            switch kind {
            case .name:
                return URIGrammar.decode(raw)

            case .ipv4:
                return raw

            case .ipv6:
                return String(raw.dropFirst().dropLast())
            }
        }

        public var description: String {
            raw
        }

        func normalized() -> Self {
            .init(
                unchecked: URIGrammar.lowercasedOutsideTriplets(raw),
                kind: kind
            )
        }
    }
}

extension URI.Host {
    /// `IPv4address = dec-octet "." dec-octet "." dec-octet "." dec-octet`,
    /// where a dec-octet is 0–255 without leading zeros.
    static func isIPv4(
        _ text: Substring
    ) -> Bool {
        let octets = text.split(
            separator: ".",
            omittingEmptySubsequences: false
        )

        guard octets.count == 4 else {
            return false
        }

        return octets.allSatisfy { octet in
            guard (1...3).contains(octet.count),
                  octet.utf8.allSatisfy(URIGrammar.isDigit),
                  let value = Int(octet),
                  value <= 255
            else {
                return false
            }

            return octet.count == 1 || octet.first != "0"
        }
    }

    /// `IPv6address` of §3.2.2: eight groups, or fewer around one `::`, with
    /// an optional trailing IPv4 address counting as two groups.
    static func isIPv6(
        _ text: Substring
    ) -> Bool {
        let head: Substring
        let tail: Substring?

        if let range = text.firstRange(of: "::") {
            head = text[..<range.lowerBound]
            let after = text[range.upperBound...]

            guard after.firstRange(of: "::") == nil else {
                return false
            }

            tail = after
        } else {
            head = text
            tail = nil
        }

        guard let tail else {
            return groupCount(head, allowsIPv4: true) == 8
        }

        guard let headCount = groupCount(head, allowsIPv4: false),
              let tailCount = groupCount(tail, allowsIPv4: true)
        else {
            return false
        }

        return headCount + tailCount <= 7
    }

    private static func groupCount(
        _ part: Substring,
        allowsIPv4: Bool
    ) -> Int? {
        guard !part.isEmpty else {
            return 0
        }

        let pieces = part.split(
            separator: ":",
            omittingEmptySubsequences: false
        )
        var count = 0

        for (index, piece) in pieces.enumerated() {
            if allowsIPv4,
               index == pieces.count - 1,
               piece.contains(".") {
                guard isIPv4(piece) else {
                    return nil
                }

                count += 2
                continue
            }

            guard (1...4).contains(piece.count),
                  piece.utf8.allSatisfy(URIGrammar.isHex)
            else {
                return nil
            }

            count += 1
        }

        return count
    }
}
