import Primitives

public extension URI {
    /// A `file` URI (RFC 8089) for a local, absolute, unix path.
    ///
    /// Accepts `file:///path`, `file:/path` and `file://localhost/path`.
    /// A segment that decodes to `/` or NUL is rejected, so `filePath` never
    /// gains separators the URI did not show.
    struct File: CodableInvariant, Sendable, Hashable, CustomStringConvertible {
        public typealias Raw = String

        public let uri: URI

        public init(
            _ raw: String
        ) throws(URIError) {
            try self.init(
                URI(raw)
            )
        }

        public init(
            _ uri: URI
        ) throws(URIError) {
            guard uri.scheme == .file else {
                throw .unexpectedScheme(
                    found: uri.scheme.raw,
                    expected: [Scheme.file.raw]
                )
            }

            if let authority = uri.authority {
                guard authority.userInfo == nil,
                      authority.port == nil,
                      authority.host.isEmpty || authority.host.value.lowercased() == "localhost"
                else {
                    throw .unexpectedComponent("remote authority", in: uri.raw)
                }
            }

            guard uri.path.isAbsolute else {
                throw .invalidPath(uri.raw)
            }

            for segment in uri.path.segments {
                let value = segment.value

                guard !value.contains("/"), !value.contains("\0") else {
                    throw .invalidSegment(segment.raw)
                }
            }

            self.uri = uri
        }

        /// `file:///…` from an absolute unix path; each name is percent-encoded.
        public init(
            filePath: String
        ) throws(URIError) {
            guard filePath.hasPrefix("/") else {
                throw .invalidPath(filePath)
            }

            let segments = filePath
                .dropFirst()
                .split(
                    separator: "/",
                    omittingEmptySubsequences: false
                )
                .map {
                    Path.Segment(value: String($0))
                }

            try self.init(
                URI(
                    scheme: .file,
                    authority: Authority(host: .name("")),
                    path: Path(segments: segments, absolute: true)
                )
            )
        }

        /// The decoded path (`/Users/me/a b.txt`).
        public var filePath: String {
            "/" + uri.path.segments
                .map(\.value)
                .joined(separator: "/")
        }

        public var raw: String {
            uri.raw
        }

        public var description: String {
            raw
        }
    }
}
