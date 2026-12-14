import TestFlows
import URI

extension URITestSuite {
    /// RFC 3986 §5.4, verbatim.
    static let resolutionBase = "http://a/b/c/d;p?q"

    static let normalExamples: [(String, String)] = [
        ("g:h", "g:h"),
        ("g", "http://a/b/c/g"),
        ("./g", "http://a/b/c/g"),
        ("g/", "http://a/b/c/g/"),
        ("/g", "http://a/g"),
        ("//g", "http://g"),
        ("?y", "http://a/b/c/d;p?y"),
        ("g?y", "http://a/b/c/g?y"),
        ("#s", "http://a/b/c/d;p?q#s"),
        ("g#s", "http://a/b/c/g#s"),
        ("g?y#s", "http://a/b/c/g?y#s"),
        (";x", "http://a/b/c/;x"),
        ("g;x", "http://a/b/c/g;x"),
        ("g;x?y#s", "http://a/b/c/g;x?y#s"),
        ("", "http://a/b/c/d;p?q"),
        (".", "http://a/b/c/"),
        ("./", "http://a/b/c/"),
        ("..", "http://a/b/"),
        ("../", "http://a/b/"),
        ("../g", "http://a/b/g"),
        ("../..", "http://a/"),
        ("../../", "http://a/"),
        ("../../g", "http://a/g"),
    ]

    static let abnormalExamples: [(String, String)] = [
        ("../../../g", "http://a/g"),
        ("../../../../g", "http://a/g"),
        ("/./g", "http://a/g"),
        ("/../g", "http://a/g"),
        ("g.", "http://a/b/c/g."),
        (".g", "http://a/b/c/.g"),
        ("g..", "http://a/b/c/g.."),
        ("..g", "http://a/b/c/..g"),
        ("./../g", "http://a/b/g"),
        ("./g/.", "http://a/b/c/g/"),
        ("g/./h", "http://a/b/c/g/h"),
        ("g/../h", "http://a/b/c/h"),
        ("g;x=1/./y", "http://a/b/c/g;x=1/y"),
        ("g;x=1/../y", "http://a/b/c/y"),
        ("g?y/./x", "http://a/b/c/g?y/./x"),
        ("g?y/../x", "http://a/b/c/g?y/../x"),
        ("g#s/./x", "http://a/b/c/g#s/./x"),
        ("g#s/../x", "http://a/b/c/g#s/../x"),
        ("http:g", "http:g"),
    ]

    static var resolutionFlow: TestFlow {
        TestFlow(
            "uri-resolution",
            tags: ["resolution", "rfc3986"]
        ) {
            Step("§5.4.1 normal examples") {
                let base = try URI(resolutionBase)

                for (reference, expected) in normalExamples {
                    try Expect.equal(
                        try URI.Reference(reference).resolved(against: base).raw,
                        expected,
                        "'\(reference)'"
                    )
                }
            }

            Step("§5.4.2 abnormal examples") {
                let base = try URI(resolutionBase)

                for (reference, expected) in abnormalExamples {
                    try Expect.equal(
                        base.resolving(try URI.Reference(reference)).raw,
                        expected,
                        "'\(reference)'"
                    )
                }
            }

            Step("trailing slash on the base changes the result") {
                try Expect.equal(
                    try URI("https://example.com/users").resolving(URI.Reference("123")).raw,
                    "https://example.com/123",
                    "without slash the last segment is replaced"
                )
                try Expect.equal(
                    try URI("https://example.com/users/").resolving(URI.Reference("123")).raw,
                    "https://example.com/users/123",
                    "with slash the segment is added"
                )
                try Expect.equal(
                    try URI("https://example.com").resolving(URI.Reference("a")).raw,
                    "https://example.com/a",
                    "an empty base path with an authority merges as '/'"
                )
            }

            Step("every resolved URI parses back to itself") {
                let base = try URI(resolutionBase)

                for (reference, _) in normalExamples + abnormalExamples {
                    let resolved = base.resolving(try URI.Reference(reference))

                    try Expect.equal(
                        try URI(resolved.raw),
                        resolved,
                        "'\(reference)'"
                    )
                }

                let scheme = try URI("x:a")
                let resolved = scheme.resolving(try URI.Reference("..//b"))

                try Expect.equal(
                    try URI(resolved.raw),
                    resolved,
                    "a '//' path without authority stays parseable"
                )
            }
        }
    }
}
