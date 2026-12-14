/// The five components shared by `URI` and `URI.Reference`, with the
/// Appendix B decomposition, the §3.3/§4.2 path-form rules and §5.3
/// recomposition.
struct URIParts: Sendable, Hashable {
    var scheme: URI.Scheme?
    var authority: URI.Authority?
    var path: URI.Path
    var query: URI.Query?
    var fragment: URI.Fragment?

    /// `^(([^:/?#]+):)?(//([^/?#]*))?([^?#]*)(\?([^#]*))?(#(.*))?` (Appendix B),
    /// then each component through its own grammar.
    static func parse(
        _ raw: String
    ) throws(URIError) -> Self {
        var rest = Substring(raw)
        var scheme: URI.Scheme?

        if let delimiter = rest.firstIndex(where: { ":/?#".contains($0) }),
           rest[delimiter] == ":",
           delimiter > rest.startIndex {
            scheme = try URI.Scheme(
                String(rest[..<delimiter])
            )
            rest = rest[rest.index(after: delimiter)...]
        }

        var fragment: URI.Fragment?

        if let hash = rest.firstIndex(of: "#") {
            fragment = try URI.Fragment(
                String(rest[rest.index(after: hash)...])
            )
            rest = rest[..<hash]
        }

        var query: URI.Query?

        if let question = rest.firstIndex(of: "?") {
            query = try URI.Query(
                String(rest[rest.index(after: question)...])
            )
            rest = rest[..<question]
        }

        var authority: URI.Authority?

        if rest.hasPrefix("//") {
            let start = rest.index(rest.startIndex, offsetBy: 2)
            let end = rest[start...].firstIndex(of: "/") ?? rest.endIndex

            authority = try URI.Authority(
                String(rest[start..<end])
            )
            rest = rest[end...]
        }

        let parts = Self(
            scheme: scheme,
            authority: authority,
            path: try URI.Path(String(rest)),
            query: query,
            fragment: fragment
        )

        try parts.checkPathForm()

        return parts
    }

    func checkPathForm() throws(URIError) {
        if authority != nil {
            guard path.isEmpty || path.isAbsolute else {
                throw .pathMustBeAbsoluteWithAuthority(rendered)
            }

            return
        }

        guard !path.raw.hasPrefix("//") else {
            throw .pathStartsWithDoubleSlash(rendered)
        }

        if scheme == nil, !path.isAbsolute {
            let first = path.raw.prefix {
                $0 != "/"
            }

            guard !first.contains(":") else {
                throw .colonInFirstSegment(rendered)
            }
        }
    }

    /// §5.3 recomposition.
    var rendered: String {
        var result = ""

        if let scheme {
            result += scheme.raw + ":"
        }

        if let authority {
            result += "//" + authority.raw
        }

        result += path.raw

        if let query {
            result += "?" + query.raw
        }

        if let fragment {
            result += "#" + fragment.raw
        }

        return result
    }
}

extension URIParts {
    /// §5.2.2, strict: a reference with a scheme is taken as is.
    func resolved(
        against base: URIParts
    ) -> URIParts {
        var target = URIParts(
            scheme: nil,
            authority: nil,
            path: .empty,
            query: nil,
            fragment: fragment
        )

        if let scheme {
            target.scheme = scheme
            target.authority = authority
            target.path = path.removingDotSegments()
            target.query = query
        } else {
            if let authority {
                target.authority = authority
                target.path = path.removingDotSegments()
                target.query = query
            } else {
                if path.isEmpty {
                    target.path = base.path
                    target.query = query ?? base.query
                } else {
                    if path.isAbsolute {
                        target.path = path.removingDotSegments()
                    } else {
                        target.path = URI.Path.merging(
                            base: base.path,
                            baseHasAuthority: base.authority != nil,
                            reference: path
                        )
                        .removingDotSegments()
                    }

                    target.query = query
                }

                target.authority = base.authority
            }

            target.scheme = base.scheme
        }

        // Without an authority a path cannot start with "//"; "/." keeps the
        // same resource and keeps the result parseable.
        if target.authority == nil, target.path.raw.hasPrefix("//") {
            target.path = URI.Path(unchecked: "/." + target.path.raw)
        }

        return target
    }

    /// §6.2.2 syntax-based and §6.2.3 scheme-based normalization.
    func normalized() -> URIParts {
        var path = URI.Path(
            unchecked: URIGrammar.normalizePercentEncoding(self.path.raw)
        )

        if scheme != nil {
            path = path.removingDotSegments()

            if authority != nil, path.isEmpty, scheme?.emptyPathIsRoot == true {
                path = .root
            }

            if authority == nil, path.raw.hasPrefix("//") {
                path = URI.Path(unchecked: "/." + path.raw)
            }
        }

        return URIParts(
            scheme: scheme,
            authority: authority?.normalized(for: scheme),
            path: path,
            query: query.map {
                URI.Query(
                    unchecked: URIGrammar.normalizePercentEncoding($0.raw)
                )
            },
            fragment: fragment.map {
                URI.Fragment(
                    unchecked: URIGrammar.normalizePercentEncoding($0.raw)
                )
            }
        )
    }
}
