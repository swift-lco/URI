/// Character classes and percent-encoding of RFC 3986 §2.
///
/// Every check works on UTF-8 bytes; anything outside ASCII is rejected by
/// the component validators (IRIs are out of scope).
enum URIGrammar {
    static let percent = UInt8(ascii: "%")

    static func isAlpha(
        _ byte: UInt8
    ) -> Bool {
        (byte >= 0x41 && byte <= 0x5A) || (byte >= 0x61 && byte <= 0x7A)
    }

    static func isDigit(
        _ byte: UInt8
    ) -> Bool {
        byte >= 0x30 && byte <= 0x39
    }

    static func isHex(
        _ byte: UInt8
    ) -> Bool {
        isDigit(byte)
            || (byte >= 0x41 && byte <= 0x46)
            || (byte >= 0x61 && byte <= 0x66)
    }

    /// `unreserved = ALPHA / DIGIT / "-" / "." / "_" / "~"` (§2.3)
    static func isUnreserved(
        _ byte: UInt8
    ) -> Bool {
        isAlpha(byte)
            || isDigit(byte)
            || byte == UInt8(ascii: "-")
            || byte == UInt8(ascii: ".")
            || byte == UInt8(ascii: "_")
            || byte == UInt8(ascii: "~")
    }

    /// `sub-delims = "!" / "$" / "&" / "'" / "(" / ")" / "*" / "+" / "," / ";" / "="` (§2.2)
    static func isSubDelimiter(
        _ byte: UInt8
    ) -> Bool {
        switch byte {
        case UInt8(ascii: "!"),
             UInt8(ascii: "$"),
             UInt8(ascii: "&"),
             UInt8(ascii: "'"),
             UInt8(ascii: "("),
             UInt8(ascii: ")"),
             UInt8(ascii: "*"),
             UInt8(ascii: "+"),
             UInt8(ascii: ","),
             UInt8(ascii: ";"),
             UInt8(ascii: "="):
            return true

        default:
            return false
        }
    }

    /// `pchar` without `pct-encoded` (§3.3).
    static func isPathCharacter(
        _ byte: UInt8
    ) -> Bool {
        isUnreserved(byte)
            || isSubDelimiter(byte)
            || byte == UInt8(ascii: ":")
            || byte == UInt8(ascii: "@")
    }

    /// `query` and `fragment` without `pct-encoded` (§3.4, §3.5).
    static func isQueryCharacter(
        _ byte: UInt8
    ) -> Bool {
        isPathCharacter(byte)
            || byte == UInt8(ascii: "/")
            || byte == UInt8(ascii: "?")
    }

    /// `userinfo` without `pct-encoded` (§3.2.1).
    static func isUserInfoCharacter(
        _ byte: UInt8
    ) -> Bool {
        isUnreserved(byte)
            || isSubDelimiter(byte)
            || byte == UInt8(ascii: ":")
    }

    /// `reg-name` without `pct-encoded` (§3.2.2).
    static func isRegisteredNameCharacter(
        _ byte: UInt8
    ) -> Bool {
        isUnreserved(byte) || isSubDelimiter(byte)
    }

    /// True when every byte is allowed or part of a well-formed `%XX` triplet.
    static func conforms(
        _ text: some StringProtocol,
        allowing allowed: (UInt8) -> Bool
    ) -> Bool {
        let bytes = Array(text.utf8)
        var index = 0

        while index < bytes.count {
            let byte = bytes[index]

            if byte == percent {
                guard index + 2 < bytes.count,
                      isHex(bytes[index + 1]),
                      isHex(bytes[index + 2])
                else {
                    return false
                }

                index += 3
                continue
            }

            guard allowed(byte) else {
                return false
            }

            index += 1
        }

        return true
    }

    /// Percent-encodes every UTF-8 byte that `allowed` rejects, with uppercase hex (§2.1).
    static func encode(
        _ value: some StringProtocol,
        allowing allowed: (UInt8) -> Bool
    ) -> String {
        var result = ""
        result.reserveCapacity(value.utf8.count)

        for byte in value.utf8 {
            if allowed(byte) {
                result.unicodeScalars.append(
                    Unicode.Scalar(byte)
                )
            } else {
                appendTriplet(
                    byte,
                    to: &result
                )
            }
        }

        return result
    }

    /// Decodes every `%XX` triplet. Bytes that do not form valid UTF-8 are replaced.
    static func decode(
        _ text: some StringProtocol,
        plusAsSpace: Bool = false
    ) -> String {
        let bytes = Array(text.utf8)
        var decoded: [UInt8] = []
        decoded.reserveCapacity(bytes.count)
        var index = 0

        while index < bytes.count {
            let byte = bytes[index]

            if byte == percent,
               index + 2 < bytes.count,
               let high = hexValue(bytes[index + 1]),
               let low = hexValue(bytes[index + 2]) {
                decoded.append(high << 4 | low)
                index += 3
                continue
            }

            if plusAsSpace && byte == UInt8(ascii: "+") {
                decoded.append(UInt8(ascii: " "))
            } else {
                decoded.append(byte)
            }

            index += 1
        }

        return String(
            decoding: decoded,
            as: UTF8.self
        )
    }

    /// §6.2.2.1 and §6.2.2.2: uppercase the hex digits of every triplet and
    /// decode triplets that encode an unreserved character.
    static func normalizePercentEncoding(
        _ text: some StringProtocol
    ) -> String {
        let bytes = Array(text.utf8)
        var result = ""
        result.reserveCapacity(bytes.count)
        var index = 0

        while index < bytes.count {
            let byte = bytes[index]

            if byte == percent,
               index + 2 < bytes.count,
               let high = hexValue(bytes[index + 1]),
               let low = hexValue(bytes[index + 2]) {
                let value = high << 4 | low

                if isUnreserved(value) {
                    result.unicodeScalars.append(
                        Unicode.Scalar(value)
                    )
                } else {
                    appendTriplet(
                        value,
                        to: &result
                    )
                }

                index += 3
                continue
            }

            result.unicodeScalars.append(
                Unicode.Scalar(byte)
            )
            index += 1
        }

        return result
    }

    /// Lowercases ASCII letters outside `%XX` triplets; triplets get uppercase hex.
    static func lowercasedOutsideTriplets(
        _ text: some StringProtocol
    ) -> String {
        let normalized = normalizePercentEncoding(text)
        let bytes = Array(normalized.utf8)
        var result = ""
        result.reserveCapacity(bytes.count)
        var index = 0

        while index < bytes.count {
            let byte = bytes[index]

            if byte == percent, index + 2 < bytes.count {
                result.unicodeScalars.append(Unicode.Scalar(bytes[index]))
                result.unicodeScalars.append(Unicode.Scalar(bytes[index + 1]))
                result.unicodeScalars.append(Unicode.Scalar(bytes[index + 2]))
                index += 3
                continue
            }

            let lowered = (byte >= 0x41 && byte <= 0x5A) ? byte + 0x20 : byte
            result.unicodeScalars.append(
                Unicode.Scalar(lowered)
            )
            index += 1
        }

        return result
    }

    private static func hexValue(
        _ byte: UInt8
    ) -> UInt8? {
        switch byte {
        case 0x30...0x39:
            return byte - 0x30

        case 0x41...0x46:
            return byte - 0x41 + 10

        case 0x61...0x66:
            return byte - 0x61 + 10

        default:
            return nil
        }
    }

    private static func appendTriplet(
        _ byte: UInt8,
        to result: inout String
    ) {
        let digits = Array("0123456789ABCDEF".utf8)

        result.unicodeScalars.append("%")
        result.unicodeScalars.append(
            Unicode.Scalar(digits[Int(byte >> 4)])
        )
        result.unicodeScalars.append(
            Unicode.Scalar(digits[Int(byte & 0x0F)])
        )
    }
}
