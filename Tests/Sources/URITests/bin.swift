import TestFlows

@main
enum URITestMain {
    static func main() async {
        await TestFlowCLI.run(
            suite: URITestSuite.self
        )
    }
}

enum URITestSuite: TestFlowRegistry {
    static let title = "URI: RFC 3986 parsing, resolution, normalization, typed views"

    static let flows: [TestFlow] = [
        parsingFlow,
        rejectionFlow,
        roundTripFlow,
        resolutionFlow,
        normalizationFlow,
        constructionFlow,
        originFlow,
        fileFlow,
        foundationFlow,
        codableFlow,
    ]
}
