import XCTest
#if SWIFT_PACKAGE
@testable import MBoardCore
#endif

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
            let result = try await AIWriting.generate("မနက်ဖြန် ၃ နာရီ", mode: mode, tone: .natural, provider: .gemini, key: mode.rawValue, session: session)
            XCTAssertEqual(result, "မနက်ဖြန် ၃ နာရီ")
        }
        for (key, failure) in [("blank", AIWriting.Failure.incomplete), ("truncated", .incomplete), ("quota", .quota)] {
            do {
                _ = try await AIWriting.generate("စာ", mode: .thai, tone: .polite, provider: .gemini, key: key, session: session)
                XCTFail("Unexpected preview for " + key)
            } catch let error as AIWriting.Failure {
                XCTAssertEqual(error, failure)
            }
        }
    }
}

final class ClaudeFixture: URLProtocol {
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        XCTAssertEqual(request.url?.absoluteString, "https://api.anthropic.com/v1/messages")
        XCTAssertEqual(request.value(forHTTPHeaderField: "anthropic-version"), "2023-06-01")
        XCTAssertNil(request.value(forHTTPHeaderField: "x-goog-api-key"))
        let fixture = request.value(forHTTPHeaderField: "x-api-key")
        do {
            let json: Any
            if let stream = request.httpBodyStream {
                stream.open()
                defer { stream.close() }
                json = try JSONSerialization.jsonObject(with: stream)
            } else {
                json = try JSONSerialization.jsonObject(with: XCTUnwrap(request.httpBody))
            }
            let body = try XCTUnwrap(json as? [String: Any])
            XCTAssertEqual(body["model"] as? String, "claude-haiku-5-5")
            XCTAssertEqual(body["messages"] as? [[String: String]], [["role": "user", "content": "မနက်ဖြန် ဆိုင်ဖွင့်လား"]])
            if let fixture, let mode = WritingMode(rawValue: fixture) {
                XCTAssertTrue(try XCTUnwrap(body["system"] as? String).contains(mode.instruction))
            }
        } catch { XCTFail("Invalid Claude request body") }
        let reason = fixture == "truncated" ? "max_tokens" : "end_turn"
        let output = ["english": "Is the shop open tomorrow?", "thai": "พรุ่งนี้ร้านเปิดไหม", "burmese": "မနက်ဖြန် ဆိုင်ဖွင့်ပါသလား။"][fixture ?? ""] ?? ""
        let body = """
        {"stop_reason":"\(reason)","content":[{"type":"thinking","thinking":"internal"},{"type":"text","text":"\(output)"}]}
        """
        let status = ["wrong-key": 401, "credits": 400, "request": 400][fixture ?? ""] ?? 200
        let error = fixture == "credits" ? "Your credit balance is too low to access the Anthropic API." : "Invalid request."
        let payload = status == 400 ? #"{"error":{"message":"\#(error)"}}"# : body
        let response = HTTPURLResponse(url: request.url!, statusCode: status,
                                       httpVersion: nil, headerFields: nil)!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data(payload.utf8))
        client?.urlProtocolDidFinishLoading(self)
    }
    override func stopLoading() {}
}

extension AIWritingTests {
    func testClaudeModesAndFailures() async throws {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [ClaudeFixture.self]
        let session = URLSession(configuration: config)
        defer { session.invalidateAndCancel() }
        func generate(_ key: String, mode: WritingMode) async throws -> String {
            try await AIWriting.generate("မနက်ဖြန် ဆိုင်ဖွင့်လား", mode: mode, tone: .natural, provider: .claude,
                                         key: key, session: session)
        }
        for (mode, expected) in [(WritingMode.english, "Is the shop open tomorrow?"), (.thai, "พรุ่งนี้ร้านเปิดไหม"), (.burmese, "မနက်ဖြန် ဆိုင်ဖွင့်ပါသလား။")] {
            let result = try await generate(mode.rawValue, mode: mode)
            XCTAssertEqual(result, expected)
        }
        for (key, failure) in [("wrong-key", AIWriting.Failure.credential), ("credits", .creditBalance), ("request", .invalidRequest), ("truncated", .incomplete), ("empty", .incomplete)] {
            do {
                _ = try await generate(key, mode: .english)
                XCTFail("Unexpected preview for " + key)
            } catch let error as AIWriting.Failure {
                XCTAssertEqual(error, failure)
            }
        }
    }
}
