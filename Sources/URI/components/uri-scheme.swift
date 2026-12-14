import Primitives

public extension URI {
    /// `scheme = ALPHA *( ALPHA / DIGIT / "+" / "-" / "." )` (§3.1).
    ///
    /// An open set: any valid name is a scheme, the static members are the
    /// ones we know facts about. Schemes are case-insensitive, so the name is
    /// lowercased at construction; this is the one component a parse does not
    /// keep exactly as written.
    struct Scheme: CodableInvariant, Sendable, Hashable, CustomStringConvertible {
        public typealias Raw = String

        public let raw: String

        public init(
            _ raw: String
        ) throws(URIError) {
            let bytes = Array(raw.utf8)

            guard let first = bytes.first,
                  URIGrammar.isAlpha(first),
                  bytes.allSatisfy({
                      URIGrammar.isAlpha($0)
                          || URIGrammar.isDigit($0)
                          || $0 == UInt8(ascii: "+")
                          || $0 == UInt8(ascii: "-")
                          || $0 == UInt8(ascii: ".")
                  })
            else {
                throw .invalidScheme(raw)
            }

            self.raw = URIGrammar.lowercasedOutsideTriplets(raw)
        }

        init(
            known raw: StaticString
        ) {
            self.raw = raw.description
        }

        public var description: String {
            raw
        }
    }
}

public extension URI.Scheme {
    static let http = Self(known: "http")
    static let https = Self(known: "https")
    static let ws = Self(known: "ws")
    static let wss = Self(known: "wss")
    static let file = Self(known: "file")
    static let ftp = Self(known: "ftp")
    static let ssh = Self(known: "ssh")
    static let sftp = Self(known: "sftp")
    static let smb = Self(known: "smb")
    static let s3 = Self(known: "s3")
    static let mailto = Self(known: "mailto")

    /// The port a URI of this scheme uses when it names none (§6.2.3).
    var defaultPort: URI.Port? {
        let number: Int

        switch raw {
        case "http", "ws":
            number = 80

        case "https", "wss":
            number = 443

        case "ftp":
            number = 21

        case "ssh", "sftp":
            number = 22

        case "smb":
            number = 445

        default:
            return nil
        }

        return URI.Port(
            unchecked: number
        )
    }

    /// Schemes whose empty path with an authority means `/` (§6.2.3).
    internal var emptyPathIsRoot: Bool {
        switch raw {
        case "http", "https", "ws", "wss":
            return true

        default:
            return false
        }
    }
}
