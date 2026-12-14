import TestFlows
import URI

enum URIExpect {
    /// Expects `operation` to throw exactly `expected`.
    static func failure(
        _ expected: URIError,
        _ label: String,
        _ operation: () throws -> Void
    ) throws {
        do {
            try operation()
        } catch let error as URIError {
            try Expect.equal(
                error,
                expected,
                label
            )
            return
        } catch {
            try Expect.true(
                false,
                "\(label): expected \(expected), got \(error)"
            )
            return
        }

        try Expect.true(
            false,
            "\(label): expected \(expected), nothing was thrown"
        )
    }
}
