import Primitives

/// An absolute URI: `scheme ":" hier-part [ "?" query ] [ "#" fragment ]` (RFC 3986 §3).
///
/// Parsing keeps every component exactly as written (only the scheme is
/// lowercased), so `URI(text).raw == text` for valid input. `==` compares that
/// exact form; `isEquivalent(to:)` compares normalized forms.
public struct URI: CodableInvariant, Sendable, Hashable, CustomStringConvertible {
    public typealias Raw = String

    let parts: URIParts

    public init(
        _ raw: String
    ) throws(URIError) {
        let parts = try URIParts.parse(raw)

        guard parts.scheme != nil else {
            throw .missingScheme(raw)
        }

        self.parts = parts
    }

    public init(
        scheme: Scheme,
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

    public var scheme: Scheme {
        // Every initializer requires a scheme; the fallback is unreachable.
        parts.scheme ?? .http
    }

    public var authority: Authority? {
        parts.authority
    }

    public var host: Host? {
        parts.authority?.host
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

    public var raw: String {
        parts.rendered
    }

    public var description: String {
        raw
    }

    /// This URI as a reference, for resolving or storing next to relative ones.
    public var reference: Reference {
        Reference(
            unchecked: parts
        )
    }
}

public extension URI {
    /// §6.2.2 and §6.2.3: lowercase host, uppercase percent-encoding hex,
    /// unreserved characters decoded, dot segments removed, empty and default
    /// ports dropped, `/` for an empty http(s)/ws(s) path.
    func normalized() -> URI {
        URI(
            unchecked: parts.normalized()
        )
    }

    /// True when both name the same resource by §6.2.2 and §6.2.3.
    func isEquivalent(
        to other: URI
    ) -> Bool {
        normalized() == other.normalized()
    }

    /// Resolves `reference` with this URI as its base (§5.2).
    func resolving(
        _ reference: Reference
    ) -> URI {
        reference.resolved(
            against: self
        )
    }

    func withPath(
        _ path: Path
    ) throws(URIError) -> URI {
        try URI(
            scheme: scheme,
            authority: authority,
            path: path,
            query: query,
            fragment: fragment
        )
    }

    func withQuery(
        _ query: Query?
    ) -> URI {
        var parts = parts
        parts.query = query
        return URI(unchecked: parts)
    }

    func withFragment(
        _ fragment: Fragment?
    ) -> URI {
        var parts = parts
        parts.fragment = fragment
        return URI(unchecked: parts)
    }

    func appending(
        value segment: String
    ) -> URI {
        var parts = parts
        parts.path = parts.path.appending(value: segment)

        // An authority needs an absolute path; appending to an empty one adds the root.
        if parts.authority != nil, !parts.path.isAbsolute {
            parts.path = URI.Path(unchecked: "/" + parts.path.raw)
        }

        return URI(unchecked: parts)
    }
}
