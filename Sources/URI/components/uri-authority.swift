import Primitives

public extension URI {
    /// `authority = [ userinfo "@" ] host [ ":" port ]` (§3.2).
    ///
    /// Keeps the port exactly as written, including an empty one (`host:`)
    /// and leading zeros, so rendering gives back the parsed text.
    struct Authority: CodableInvariant, Sendable, Hashable, CustomStringConvertible {
        public typealias Raw = String

        public let userInfo: UserInfo?
        public let host: Host

        /// `nil`: no `:`; empty: `host:`; otherwise the digits as written.
        private let portText: String?

        public init(
            host: Host,
            port: Port? = nil,
            userInfo: UserInfo? = nil
        ) {
            self.userInfo = userInfo
            self.host = host
            self.portText = port.map {
                String($0.raw)
            }
        }

        public init(
            _ raw: String
        ) throws(URIError) {
            var rest = Substring(raw)

            if let at = rest.firstIndex(of: "@") {
                self.userInfo = try UserInfo(
                    String(rest[..<at])
                )
                rest = rest[rest.index(after: at)...]
            } else {
                self.userInfo = nil
            }

            let hostText: Substring
            let portText: Substring?

            if rest.first == "[" {
                guard let close = rest.firstIndex(of: "]") else {
                    throw .invalidHost(String(rest))
                }

                let afterClose = rest.index(after: close)
                hostText = rest[..<afterClose]

                let tail = rest[afterClose...]

                if tail.isEmpty {
                    portText = nil
                } else if tail.first == ":" {
                    portText = tail.dropFirst()
                } else {
                    throw .invalidHost(String(rest))
                }
            } else if let colon = rest.lastIndex(of: ":") {
                hostText = rest[..<colon]
                portText = rest[rest.index(after: colon)...]
            } else {
                hostText = rest
                portText = nil
            }

            self.host = try Host(
                String(hostText)
            )

            if let portText, !portText.isEmpty {
                guard portText.utf8.allSatisfy(URIGrammar.isDigit) else {
                    throw .invalidPort(String(portText))
                }

                guard let number = Int(portText) else {
                    throw .invalidPort(String(portText))
                }

                _ = try Port(number)
            }

            self.portText = portText.map(String.init)
        }

        private init(
            userInfo: UserInfo?,
            host: Host,
            portText: String?
        ) {
            self.userInfo = userInfo
            self.host = host
            self.portText = portText
        }

        /// The port, or `nil` when none is given or the port is empty (`host:`).
        public var port: Port? {
            guard let portText,
                  !portText.isEmpty,
                  let number = Int(portText)
            else {
                return nil
            }

            return Port(
                unchecked: number
            )
        }

        public var raw: String {
            var result = ""

            if let userInfo {
                result += userInfo.raw + "@"
            }

            result += host.raw

            if let portText {
                result += ":" + portText
            }

            return result
        }

        public var description: String {
            raw
        }
    }
}

extension URI.Authority {
    /// §6.2.2 and §6.2.3: lowercase host, normalized percent-encoding, no
    /// empty port, no default port, no leading zeros.
    func normalized(
        for scheme: URI.Scheme?
    ) -> Self {
        var portText: String? = port.map {
            String($0.raw)
        }

        if let port, port == scheme?.defaultPort {
            portText = nil
        }

        return .init(
            userInfo: userInfo.map {
                URI.UserInfo(
                    unchecked: URIGrammar.normalizePercentEncoding($0.raw)
                )
            },
            host: host.normalized(),
            portText: portText
        )
    }
}

public extension URI {
    /// `userinfo = *( unreserved / pct-encoded / sub-delims / ":" )` (§3.2.1).
    struct UserInfo: CodableInvariant, Sendable, Hashable, CustomStringConvertible {
        public typealias Raw = String

        public let raw: String

        public init(
            _ raw: String
        ) throws(URIError) {
            guard URIGrammar.conforms(
                raw,
                allowing: URIGrammar.isUserInfoCharacter
            ) else {
                throw .invalidUserInfo(raw)
            }

            self.raw = raw
        }

        /// Encodes a user name; `:` is encoded, so no password part can appear.
        public init(
            user: String
        ) {
            self.raw = URIGrammar.encode(
                user,
                allowing: {
                    URIGrammar.isUserInfoCharacter($0) && $0 != UInt8(ascii: ":")
                }
            )
        }

        init(
            unchecked raw: String
        ) {
            self.raw = raw
        }

        /// The decoded text before the first `:`.
        public var user: String {
            let encoded = raw.split(
                separator: ":",
                maxSplits: 1,
                omittingEmptySubsequences: false
            ).first ?? ""

            return URIGrammar.decode(encoded)
        }

        public var description: String {
            raw
        }
    }

    /// `port = *DIGIT` (§3.2.3), limited to what a port can be: 0...65535.
    struct Port: CodableInvariant, Sendable, Hashable, CustomStringConvertible {
        public typealias Raw = Int

        public let raw: Int

        public init(
            _ raw: Int
        ) throws(URIError) {
            guard (0...65_535).contains(raw) else {
                throw .invalidPort(String(raw))
            }

            self.raw = raw
        }

        init(
            unchecked raw: Int
        ) {
            self.raw = raw
        }

        public var description: String {
            String(raw)
        }
    }
}
