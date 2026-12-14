import TestFlows
import URI

extension URITestSuite {
    static let roundTripURIs: [String] = [
        "foo://example.com:8042/over/there?name=ferret#nose",
        "http://a/b/c/./../g",
        "http://host:/",
        "http://host:0080/x",
        "foo://a/b//c/",
        "http://a/%7euser",
        "http://a/%7Euser",
        "file:///x",
        "file:/x",
        "file://localhost/x",
        "a:",
        "x:?#",
        "http://a?#",
        "s3://bucket/key/with%2Fslash",
        "http://u:p@h/",
        "http://[::1]:8080/",
        "urn:isbn:9780140449136",
        "mailto:levi@example.com?subject=a%20b",
        "agentic://runtime/sessions/123",
    ]

    static let roundTripReferences: [String] = [
        "",
        "#f",
        "?q",
        "//h",
        "../a",
        "a/b/",
        "g;x=1/../y",
        "./a:b",
        "/a//b",
    ]

    static var roundTripFlow: TestFlow {
        TestFlow(
            "uri-round-trip",
            tags: ["parsing", "rendering"]
        ) {
            Step("URIs render exactly as parsed") {
                for text in roundTripURIs {
                    try Expect.equal(try URI(text).raw, text, text)
                }
            }

            Step("references render exactly as parsed") {
                for text in roundTripReferences {
                    try Expect.equal(try URI.Reference(text).raw, text, "'\(text)'")
                }
            }

            Step("the scheme is the one part lowercased at parse") {
                try Expect.equal(try URI("HTTP://A/B").raw, "http://A/B", "scheme only")
                try Expect.equal(try URI.Scheme("HTTPS"), .https, "scheme equality")
            }
        }
    }

    static var normalizationFlow: TestFlow {
        TestFlow(
            "uri-normalization",
            tags: ["normalization", "rfc3986"]
        ) {
            Step("§6.2.2 example") {
                try Expect.equal(
                    try URI("eXAMPLE://a/./b/../b/%63/%7bfoo%7d").normalized().raw,
                    "example://a/b/c/%7Bfoo%7D",
                    "case, percent-encoding and dot segments"
                )
                try Expect.true(
                    try URI("example://a/b/c/%7Bfoo%7D").isEquivalent(to: URI("eXAMPLE://a/./b/../b/%63/%7bfoo%7d")),
                    "equivalent"
                )
            }

            Step("§6.2.3 scheme-based forms") {
                let forms = [
                    "http://example.com",
                    "http://example.com/",
                    "http://example.com:/",
                    "http://example.com:80/",
                    "HTTP://Example.COM:080",
                ]

                for form in forms {
                    try Expect.equal(
                        try URI(form).normalized().raw,
                        "http://example.com/",
                        form
                    )
                }

                try Expect.equal(try URI("https://a:443/x").normalized().raw, "https://a/x", "https default port")
                try Expect.equal(try URI("https://a:8443/x").normalized().raw, "https://a:8443/x", "other port kept")
                try Expect.equal(try URI("foo://a").normalized().raw, "foo://a", "empty path kept for unknown schemes")
            }

            Step("never changes what it must not") {
                try Expect.equal(try URI("http://a/%7Euser").normalized().raw, "http://a/~user", "unreserved decoded")
                try Expect.equal(try URI("http://a/a%2fb").normalized().raw, "http://a/a%2Fb", "%2F stays encoded")
                try Expect.equal(try URI("http://a/A?B#C").normalized().raw, "http://a/A?B#C", "path, query, fragment case kept")
                try Expect.equal(try URI("http://a/b/").normalized().raw, "http://a/b/", "trailing slash kept")
                try Expect.equal(try URI("http://a//b").normalized().raw, "http://a//b", "empty segments kept")
                try Expect.equal(try URI("http://[2001:DB8::7]/").normalized().raw, "http://[2001:db8::7]/", "IPv6 lowercased")
                try Expect.false(try URI("http://a/A").isEquivalent(to: URI("http://a/a")), "path case matters")
            }

            Step("== is exact, equivalence is explicit") {
                try Expect.notEqual(try URI("http://a/"), try URI("http://a"), "different text")
                try Expect.true(try URI("http://a/").isEquivalent(to: URI("http://a")), "same resource")
            }
        }
    }
}
