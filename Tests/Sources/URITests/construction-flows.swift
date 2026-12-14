import Foundation
import TestFlows
import URI

extension URITestSuite {
    static var constructionFlow: TestFlow {
        TestFlow(
            "uri-construction",
            tags: ["construction", "encoding"]
        ) {
            Step("builds a URI from parts, encoding values") {
                let uri = try URI(
                    scheme: .https,
                    authority: URI.Authority(
                        host: .name("example.com"),
                        port: URI.Port(8443)
                    ),
                    path: URI.Path.root
                        .appending(value: "a b")
                        .appending(value: "c/d"),
                    query: URI.Query(items: [
                        .init(name: "q", value: "x y&z"),
                        .init(name: "flag"),
                    ]),
                    fragment: URI.Fragment(value: "top")
                )

                try Expect.equal(
                    uri.raw,
                    "https://example.com:8443/a%20b/c%2Fd?q=x%20y%26z&flag#top",
                    "rendered"
                )
                try Expect.equal(uri.path.segments.map(\.value), ["a b", "c/d"], "decoded segments")
                try Expect.equal(uri.query?["q"], "x y&z", "decoded query value")
                try Expect.equal(try URI(uri.raw), uri, "parses back")
            }

            Step("appends segments") {
                try Expect.equal(try URI("http://a").appending(value: "b").raw, "http://a/b", "empty path gets the root")
                try Expect.equal(try URI("http://a/x/").appending(value: "b").raw, "http://a/x/b", "after a trailing slash")
                try Expect.equal(try URI("http://a/x").appending(value: "b").raw, "http://a/x/b", "after a segment")
                try Expect.equal(URI.Path.empty.appending(value: "b").raw, "b", "relative")
            }

            Step("encodes host and user names") {
                try Expect.equal(URI.Host.name("ex ample").raw, "ex%20ample", "reg-name")
                try Expect.equal(URI.Host.name("10.0.0.1").kind, .ipv4, "dotted quad is IPv4")
                try Expect.equal(try URI.Host.ipv6("::1").raw, "[::1]", "brackets added")
                try Expect.equal(URI.UserInfo(user: "a:b").raw, "a%3Ab", "no password part")
            }

            Step("schemes are an open set") {
                let custom = try URI.Scheme("agentic")

                try Expect.equal(try URI("agentic://runtime/sessions/1").scheme, custom, "custom scheme")
                try Expect.isNil(custom.defaultPort, "unknown default port")
                try Expect.equal(URI.Scheme.https.defaultPort?.raw, 443, "https")
                try Expect.equal(URI.Scheme.ssh.defaultPort?.raw, 22, "ssh")
            }

            Step("replaces query and fragment") {
                let uri = try URI("http://a/b?x#y")

                try Expect.equal(uri.withQuery(nil).raw, "http://a/b#y", "query removed")
                try Expect.equal(uri.withFragment(URI.Fragment(value: "z")).raw, "http://a/b?x#z", "fragment replaced")
                try Expect.equal(try uri.withPath(URI.Path("/c")).raw, "http://a/c?x#y", "path replaced")
            }
        }
    }

    static var originFlow: TestFlow {
        TestFlow(
            "uri-origin",
            tags: ["views", "origin"]
        ) {
            Step("accepts what WebOrigin accepted") {
                try Expect.equal(try URI.Origin("https://Example.com").raw, "https://example.com", "host lowercased")
                try Expect.equal(try URI.Origin("  https://example.com/  ").raw, "https://example.com", "trimmed, root path dropped")
                try Expect.equal(try URI.Origin("http://localhost:8080").raw, "http://localhost:8080", "port kept")
                try Expect.equal(try URI.Origin(scheme: .http, host: "Example.com", port: 8080).raw, "http://example.com:8080", "from parts")
                try Expect.equal(try URI.Origin.https("a.b").raw, "https://a.b", "https shorthand")
            }

            Step("drops the default port") {
                try Expect.equal(try URI.Origin("https://a:443"), try URI.Origin("https://a"), "same origin")
                try Expect.equal(try URI.Origin.http("a", port: 80).raw, "http://a", "from parts")
            }

            Step("rejects anything that is not an origin") {
                try URIExpect.failure(.unexpectedScheme(found: "ftp", expected: ["http", "https"]), "ftp") { _ = try URI.Origin("ftp://a") }
                try URIExpect.failure(.missingHost("https://"), "no host") { _ = try URI.Origin("https://") }
                try URIExpect.failure(.unexpectedComponent("path", in: "https://a/x"), "path") { _ = try URI.Origin("https://a/x") }
                try URIExpect.failure(.unexpectedComponent("query", in: "https://a?q"), "query") { _ = try URI.Origin("https://a?q") }
                try URIExpect.failure(.unexpectedComponent("fragment", in: "https://a#f"), "fragment") { _ = try URI.Origin("https://a#f") }
                try URIExpect.failure(.unexpectedComponent("user info", in: "https://u@a"), "user info") { _ = try URI.Origin("https://u@a") }
                try URIExpect.failure(.missingScheme(""), "blank") { _ = try URI.Origin("   ") }
            }

            Step("builds URIs on the origin") {
                let origin = try URI.Origin("https://a.b")

                try Expect.equal(origin.uri(path: try URI.Path("/x")).raw, "https://a.b/x", "with path")
                try Expect.equal(origin.uri(path: try URI.Path("x/y")).raw, "https://a.b/x/y", "relative path is rooted")
                try Expect.equal(origin.uri(path: .empty).raw, "https://a.b", "empty path")
                try Expect.equal(origin.uri.raw, "https://a.b", "bare")
                try Expect.equal(URI.Origin.https(host: .name("Docs.Example.nl")).raw, "https://docs.example.nl", "from a host value")
            }

            Step("path-only references stay unambiguous") {
                try Expect.equal(URI.Reference.path(try URI.Path("/a/b"), query: try URI.Query("v=1")).raw, "/a/b?v=1", "absolute")
                try Expect.equal(URI.Reference.path(try URI.Path("a:b/c")).raw, "./a:b/c", "colon in first segment")
                try Expect.equal(URI.Reference.path(try URI.Path("//x")).raw, "/.//x", "double slash")

                for path in ["/a/b", "a:b/c", "//x", "", "a"] {
                    let reference = URI.Reference.path(try URI.Path(path))

                    try Expect.equal(try URI.Reference(reference.raw), reference, "'\(path)' parses back")
                }
            }
        }
    }

    static var fileFlow: TestFlow {
        TestFlow(
            "uri-file",
            tags: ["views", "file", "rfc8089"]
        ) {
            Step("reads the unix forms of RFC 8089") {
                try Expect.equal(try URI.File("file:///Users/me/a%20b.txt").filePath, "/Users/me/a b.txt", "empty authority")
                try Expect.equal(try URI.File("file:/tmp/x").filePath, "/tmp/x", "no authority")
                try Expect.equal(try URI.File("file://localhost/etc/hosts").filePath, "/etc/hosts", "localhost")
                try Expect.equal(try URI.File("file:///").filePath, "/", "root")
            }

            Step("builds from a path and reads it back") {
                let file = try URI.File(filePath: "/Users/me/a b#c.txt")

                try Expect.equal(file.raw, "file:///Users/me/a%20b%23c.txt", "encoded")
                try Expect.equal(file.filePath, "/Users/me/a b#c.txt", "decoded")
            }

            Step("rejects what is not a local absolute path") {
                try URIExpect.failure(.unexpectedComponent("remote authority", in: "file://server/share"), "remote host") { _ = try URI.File("file://server/share") }
                try URIExpect.failure(.unexpectedScheme(found: "https", expected: ["file"]), "other scheme") { _ = try URI.File("https://a/b") }
                try URIExpect.failure(.invalidSegment("a%2Fb"), "encoded separator") { _ = try URI.File("file:///a%2Fb") }
                try URIExpect.failure(.invalidPath("file:a"), "relative") { _ = try URI.File("file:a") }
                try URIExpect.failure(.invalidPath("rel"), "relative file path") { _ = try URI.File(filePath: "rel") }
            }
        }
    }

    static var foundationFlow: TestFlow {
        TestFlow(
            "uri-foundation",
            tags: ["foundation"]
        ) {
            Step("converts to and from URL") {
                let uri = try URI("https://example.com:8443/a%20b?q=1#f")
                let url = try uri.url

                try Expect.equal(url.host, "example.com", "host")
                try Expect.equal(url.port, 8443, "port")
                try Expect.equal(url.absoluteString, uri.raw, "same text")
                try Expect.equal(try URI(url), uri, "back")
            }

            Step("every round-trip URI converts") {
                for text in roundTripURIs {
                    try Expect.equal(try URI(text).url.absoluteString, text, text)
                }
            }

            Step("file URIs map to file URLs") {
                let file = try URI.File(filePath: "/tmp/a b")

                try Expect.equal(file.url.path, "/tmp/a b", "path")
                try Expect.equal(try URI.File(file.url).filePath, "/tmp/a b", "back")
            }
        }
    }

    static var codableFlow: TestFlow {
        TestFlow(
            "uri-codable",
            tags: ["codable"]
        ) {
            Step("encodes as text and decodes through the parser") {
                let uri = try URI("https://a/b?c#d")
                let data = try JSONEncoder().encode([uri])

                try Expect.equal(try JSONDecoder().decode([URI].self, from: data), [uri], "round trip")

                try Expect.throwsError("invalid text does not decode") {
                    _ = try JSONDecoder().decode([URI].self, from: Data(#"["a b"]"#.utf8))
                }
            }

            Step("typed views decode with their rules") {
                let origin = try JSONDecoder().decode([URI.Origin].self, from: Data(#"["https://A.b:443"]"#.utf8))

                try Expect.equal(origin.first?.raw, "https://a.b", "normalized at decode")

                try Expect.throwsError("a path is not an origin") {
                    _ = try JSONDecoder().decode([URI.Origin].self, from: Data(#"["https://a/x"]"#.utf8))
                }

                let port = try JSONEncoder().encode([URI.Port(8080)])

                try Expect.equal(String(decoding: port, as: UTF8.self), "[8080]", "port is a number")
            }
        }
    }
}
