import Foundation

public extension URI {
    /// The same URI as a Foundation `URL`, for APIs that take one.
    ///
    /// A valid RFC 3986 URI should always convert; if Foundation refuses one
    /// anyway, that is reported, not trapped.
    var url: URL {
        get throws(URIError) {
            guard let url = URL(string: raw) else {
                throw .foundationRejected(raw)
            }

            return url
        }
    }

    init(
        _ url: URL
    ) throws(URIError) {
        try self.init(
            url.absoluteString
        )
    }
}

public extension URI.File {
    var url: URL {
        URL(
            fileURLWithPath: filePath
        )
    }

    init(
        _ url: URL
    ) throws(URIError) {
        try self.init(
            URI(url)
        )
    }
}
