import XCTest
@testable import MBoardCore

private final class GeminiFixture: URLProtocol {
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        let fixture = request.value(forHTTPHeaderField: "x-goog-api-key")
        if let fixture, let mode = WritingMode(rawValue: fixture) {
            do {
                let body: Any
                if let stream = request.httpBodyStream {
                    stream.open()
                    defer { stream.close() }
                    body = try JSONSerialization.jsonObject(with: stream)
                } else {
                    body = try JSONSerialization.jsonObject(with: XCTUnwrap(request.httpBody))
                }
                let json = try XCTUnwrap(body as? [String: Any])
                let contents = try XCTUnwrap(json["contents"] as? [[String: Any]])
                XCTAssertEqual(contents.count, 1)
                XCTAssertEqual(contents.first?["parts"] as? [[String: String]], [["text": "မနက်ဖြန် ၃ နာရီ"]])
                let system = try XCTUnwrap(json["systemInstruction"] as? [String: [[String: String]]])
                let prompt = try XCTUnwrap(system["parts"]?.first?["text"])
                XCTAssertTrue(prompt.contains(mode.instruction))
                XCTAssertTrue(prompt.contains("natural"))
            } catch {
                XCTFail("Invalid Gemini request body")
            }
        }
        let status = fixture == "quota" ? 429 : 200
        let reason = fixture == "truncated" ? "MAX_TOKENS" : "STOP"
        let output = fixture == "blank" ? " " : "မနက်ဖြန် ၃ နာရီ"
        let body = """
        {"candidates":[{"finishReason":"\(reason)","content":{"parts":[{"text":"internal","thought":true},{"text":"\(output)"}]}}]}
        """
        let url = request.url!
        XCTAssertEqual(url.host, "generativelanguage.googleapis.com")
        XCTAssertNil(url.query)
        XCTAssertEqual(request.httpMethod, "POST")
        client?.urlProtocol(self, didReceive: HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: nil)!,
                            cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data(body.utf8))
        client?.urlProtocolDidFinishLoading(self)
    }
    override func stopLoading() {}
}

final class AIWritingTests: XCTestCase {
    func testOnlyCompleteVisibleTextCanBecomeAPreview() async throws {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [GeminiFixture.self]
        let session = URLSession(configuration: config)
        defer { session.invalidateAndCancel() }
        for mode in WritingMode.allCases {
            let result = try await AIWriting.generate("မနက်ဖြန် ၃ နာရီ", mode: mode, tone: .natural, key: mode.rawValue, session: session)
            XCTAssertEqual(result, "မနက်ဖြန် ၃ နာရီ")
        }
        for (key, failure) in [("blank", AIWriting.Failure.incomplete), ("truncated", .incomplete), ("quota", .quota)] {
            do {
                _ = try await AIWriting.generate("စာ", mode: .thai, tone: .polite, key: key, session: session)
                XCTFail("Unexpected preview for " + key)
            } catch let error as AIWriting.Failure {
                XCTAssertEqual(error, failure)
            }
        }
    }
}
