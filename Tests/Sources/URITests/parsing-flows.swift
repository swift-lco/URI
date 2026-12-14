import TestFlows
import URI

extension URITestSuite {
    static var parsingFlow: TestFlow {
        TestFlow(
            "uri-parsing",
            tags: ["parsing", "rfc3986"]
        ) {
            Step("splits the §3 example into its five components") {
                let uri = try URI("foo://example.com:8042/over/there?name=ferret#nose")

                try Expect.equal(uri.scheme, .init("foo"), "scheme")
                try Expect.equal(uri.authority?.raw, "example.com:8042", "authority")
                try Expect.equal(uri.host?.raw, "example.com", "host")
                try Expect.equal(uri.authority?.port?.raw, 8042, "port")
                try Expect.equal(uri.path.raw, "/over/there", "path")
                try Expect.equal(uri.query?.raw, "name=ferret", "query")
                try Expect.equal(uri.fragment?.raw, "nose", "fragment")
            }

            Step("parses every §1.1.2 example") {
                let ldap = try URI("ldap://[2001:db8::7]/c=GB?objectClass?one")

                try Expect.equal(ldap.host?.kind, .ipv6, "ldap host is an IPv6 literal")
                try Expect.equal(ldap.host?.value, "2001:db8::7", "ldap host value drops the brackets")
                try Expect.equal(ldap.path.raw, "/c=GB", "ldap path")
                try Expect.equal(ldap.query?.raw, "objectClass?one", "ldap query keeps its '?'")

                let mailto = try URI("mailto:John.Doe@example.com")

                try Expect.isNil(mailto.authority, "mailto has no authority")
                try Expect.equal(mailto.path.raw, "John.Doe@example.com", "mailto path is rootless")

                let urn = try URI("urn:oasis:names:specification:docbook:dtd:xml:4.1.2")

                try Expect.equal(urn.path.raw, "oasis:names:specification:docbook:dtd:xml:4.1.2", "urn path keeps colons")

                let telnet = try URI("telnet://192.0.2.16:80/")

                try Expect.equal(telnet.host?.kind, .ipv4, "telnet host is IPv4")
                try Expect.equal(telnet.path.raw, "/", "telnet path")

                _ = try URI("ftp://ftp.is.co.za/rfc/rfc1808.txt")
                _ = try URI("http://www.ietf.org/rfc/rfc2396.txt")
                _ = try URI("news:comp.infosystems.www.servers.unix")
                _ = try URI("tel:+1-816-555-1212")
            }

            Step("tells hosts apart") {
                try Expect.equal(try URI.Host("192.0.2.16").kind, .ipv4, "dotted quad")
                try Expect.equal(try URI.Host("192.0.2.256").kind, .name, "out-of-range octet is a reg-name")
                try Expect.equal(try URI.Host("01.2.3.4").kind, .name, "leading zero is a reg-name")
                try Expect.equal(try URI.Host("[::]").kind, .ipv6, "unspecified address")
                try Expect.equal(try URI.Host("[::ffff:192.0.2.1]").kind, .ipv6, "embedded IPv4")
                try Expect.equal(try URI.Host("[1:2:3:4:5:6:7:8]").kind, .ipv6, "eight groups")
                try Expect.equal(try URI.Host("").kind, .name, "empty reg-name")
            }

            Step("reads authority parts") {
                let authority = try URI.Authority("u%20x:p@h:8080")

                try Expect.equal(authority.userInfo?.user, "u x", "decoded user")
                try Expect.equal(authority.host.raw, "h", "host")
                try Expect.equal(authority.port?.raw, 8080, "port")

                let emptyPort = try URI.Authority("h:")

                try Expect.isNil(emptyPort.port, "empty port reads as none")
                try Expect.equal(emptyPort.raw, "h:", "empty port is kept")

                let ipv6 = try URI.Authority("[::1]:22")

                try Expect.equal(ipv6.host.value, "::1", "bracketed host")
                try Expect.equal(ipv6.port?.raw, 22, "port after the literal")
            }

            Step("reads path segments without normalizing") {
                let path = try URI.Path("/a//b/")

                try Expect.equal(path.segments.map(\.raw), ["a", "", "b", ""], "empty segments kept")
                try Expect.true(path.isAbsolute, "absolute")
                try Expect.true(path.hasTrailingSlash, "trailing slash")
                try Expect.equal(URI.Path.empty.segments.count, 0, "empty path has no segments")
                try Expect.equal(URI.Path.root.segments.map(\.raw), [""], "root is one empty segment")
                try Expect.equal(try URI.Path("a%2Fb").segments.map(\.value), ["a/b"], "%2F stays inside its segment")
            }

            Step("reads query items as form pairs") {
                let query = try URI.Query("a=1&b=x+y&c&d=%26")

                try Expect.equal(
                    query.items,
                    [
                        .init(name: "a", value: "1"),
                        .init(name: "b", value: "x y"),
                        .init(name: "c", value: nil),
                        .init(name: "d", value: "&"),
                    ],
                    "items"
                )
                try Expect.equal(query["b"], "x y", "subscript")
            }

            Step("parses relative references") {
                let reference = try URI.Reference("../a/b?x#y")

                try Expect.isNil(reference.scheme, "no scheme")
                try Expect.isNil(reference.uri, "not a URI")
                try Expect.equal(reference.path.raw, "../a/b", "path")

                try Expect.true(try URI.Reference("").isSameDocument, "empty reference")
                try Expect.true(try URI.Reference("#top").isSameDocument, "fragment-only reference")
                try Expect.equal(try URI.Reference("//h/p").authority?.raw, "h", "network-path reference")
                try Expect.notNil(try URI.Reference("a:b").uri, "a reference with a scheme is a URI")
                try Expect.equal(try URI.Reference("./a:b").path.raw, "./a:b", "colon after a dot segment")
            }
        }
    }

    static var rejectionFlow: TestFlow {
        TestFlow(
            "uri-rejection",
            tags: ["parsing", "rfc3986", "errors"]
        ) {
            Step("a URI needs a scheme") {
                try URIExpect.failure(.missingScheme(""), "empty") { _ = try URI("") }
                try URIExpect.failure(.missingScheme("//a/b"), "network path") { _ = try URI("//a/b") }
                try URIExpect.failure(.missingScheme("/a"), "absolute path") { _ = try URI("/a") }
            }

            Step("each component checks its grammar") {
                try URIExpect.failure(.invalidScheme("1http"), "scheme starts with a digit") { _ = try URI("1http://a") }
                try URIExpect.failure(.invalidHost("a b"), "space in host") { _ = try URI("http://a b/") }
                try URIExpect.failure(.invalidPath("/%zz"), "bad triplet") { _ = try URI("http://a/%zz") }
                try URIExpect.failure(.invalidPath("/%4"), "short triplet") { _ = try URI("http://a/%4") }
                try URIExpect.failure(.invalidPath("/é"), "non-ASCII") { _ = try URI("http://a/é") }
                try URIExpect.failure(.invalidHost("[::1"), "unclosed literal") { _ = try URI("http://[::1/") }
                try URIExpect.failure(.invalidPort("99999"), "port out of range") { _ = try URI("http://a:99999/") }
                try URIExpect.failure(.invalidPort("8x"), "port with a letter") { _ = try URI("http://a:8x/") }
                try URIExpect.failure(.invalidQuery("c d"), "space in query") { _ = try URI("http://a/b?c d") }
                try URIExpect.failure(.invalidFragment("c#d"), "second '#'") { _ = try URI("http://a/b#c#d") }
                try URIExpect.failure(.invalidUserInfo("a@b"), "'@' in user info") { _ = try URI.UserInfo("a@b") }
                try URIExpect.failure(.invalidHost("b@h"), "second '@' lands in the host") { _ = try URI.Authority("a@b@h") }
            }

            Step("IPv6 literals follow §3.2.2") {
                for literal in ["[1:2:3:4:5:6:7:8:9]", "[1::2::3]", "[12345::]", "[fe80::1%25en0]", "[1:2:3]", "[v1.x]"] {
                    try URIExpect.failure(.invalidHost(literal), literal) { _ = try URI.Host(literal) }
                }
            }

            Step("path forms depend on the other components") {
                try URIExpect.failure(.colonInFirstSegment(":a"), "leading colon") { _ = try URI.Reference(":a") }
                try URIExpect.failure(.colonInFirstSegment("a:b/c"), "built relative path") {
                    _ = try URI.Reference(path: URI.Path("a:b/c"))
                }
                try URIExpect.failure(.pathMustBeAbsoluteWithAuthority("http://ab"), "rootless path with authority") {
                    _ = try URI(scheme: .http, authority: URI.Authority("a"), path: URI.Path("b"))
                }
                try URIExpect.failure(.pathStartsWithDoubleSlash("file://a"), "double slash without authority") {
                    _ = try URI(scheme: .file, path: URI.Path("//a"))
                }
                try URIExpect.failure(.invalidPath("/a"), "relative path with empty first segment") {
                    _ = try URI.Path(segments: [.init(value: ""), .init(value: "a")], absolute: false)
                }
            }
        }
    }
}
