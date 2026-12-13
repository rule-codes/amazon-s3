#if HTTPClient
    import Amazon_S3
    import Amazon_S3_HTTP_Client
    import Amazon_Signature
    import Byte
    import HTTP
    import HTTP_Client
    import HTTP_Client_Interface
    import IETF_RFC_1123
    import IETF_RFC_9110
    import Synchronization
    import Testing

    extension Amazon.S3.Bucket.Test {
        @Suite
        struct Wire {}
    }

    extension Amazon.S3.Bucket.Test.Wire {
        struct Seen: Equatable {
            var method: String
            var address: String
            var range: String?
            var signed: Bool
        }

        struct Answer: Sendable {
            var status: Int
            var fields: [String: String] = [:]
            var body: [UInt8] = []
        }

        final class Script: Sendable {
            let seen = Mutex<[Seen]>([])
            let answers: Mutex<[Answer]>

            init(_ answers: [Answer]) {
                self.answers = Mutex(answers)
            }

            func api() throws(IETF.RFC.`1123`.Domain.Error) -> Amazon.S3.API {
                let transport = HTTP.Client { [self] request throws(HTTP.Client.Error) in
                    let header = { (name: String) in request.headers.first { $0.name.description.lowercased() == name }?.value.description }
                    let authorization = header("authorization") ?? ""
                    seen.withLock {
                        $0.append(
                            Seen(
                                method: "\(request.method)",
                                address: request.target.reference ?? "",
                                range: header("range"),
                                signed: authorization.hasPrefix("AWS4-HMAC-SHA256 Credential=key/20130524/us-east-1/s3/aws4_request")
                            )
                        )
                    }
                    guard let answer = answers.withLock({ $0.isEmpty ? nil : $0.removeFirst() }) else { throw .unreachable }
                    let headers = IETF.RFC.`9110`.Message.Headers(
                        answer.fields.map { IETF.RFC.`9110`.Field(name: .init(unchecked: $0.key), value: .init(unchecked: $0.value)) }
                    )
                    return IETF.RFC.`9110`.Message.Response(status: .init(answer.status), headers: headers, content: answer.body.map { Byte($0) })
                }
                return Amazon.S3.API(
                    over: Amazon.S3.client(
                        bucket: Amazon.S3.Bucket(name: "films", host: try IETF.RFC.`1123`.Domain("store.example")),
                        credential: .init(id: "key", secret: "secret"),
                        now: { 1_369_353_600 },
                        over: transport
                    )
                )
            }
        }

        @Test
        func `the size of an object is its content length, and an absent object is refused as not found`() async throws {
            let script = Script([
                Answer(status: 200, fields: ["Content-Length": "150000000"]),
                Answer(status: 404),
                Answer(status: 200),
                Answer(status: 403, body: Array("<Error>no</Error>".utf8)),
            ])
            let s3 = try script.api()
            #expect(try await s3.objects.size(of: "films/a b.mp4") == 150_000_000)
            await #expect(throws: Amazon.S3.Failure.refused(nil, .init(404))) { try await s3.objects.size(of: "films/none") }
            await #expect(throws: Amazon.S3.Failure.unreadable) { try await s3.objects.size(of: "films/odd") }
            await #expect(throws: Amazon.S3.Failure.refused(nil, .init(403))) { try await s3.objects.size(of: "films/shut") }
            #expect(
                script.seen.withLock { $0.first } == Seen(method: "HEAD", address: "https://films.store.example/films/a%20b.mp4", range: nil, signed: true)
            )
        }

        @Test
        func `a range is the body of a 206, and any other success is unreadable`() async throws {
            let script = Script([Answer(status: 206, body: [1, 2, 3]), Answer(status: 200, body: [1, 2, 3])])
            let s3 = try script.api()
            #expect(try await s3.objects.slice("k", range: .init(offset: 5, count: 3)).map(\.bitPattern) == [1, 2, 3])
            await #expect(throws: Amazon.S3.Failure.unreadable) { try await s3.objects.slice("k", range: .init(offset: 5, count: 3)) }
            #expect(script.seen.withLock { $0.first } == Seen(method: "GET", address: "https://films.store.example/k", range: "bytes=5-7", signed: true))
        }

        @Test
        func `a removal and a creation succeed on a success, and a 404, a 409 and a lost send are failures`() async throws {
            let script = Script([Answer(status: 204), Answer(status: 404), Answer(status: 200), Answer(status: 409), Answer(status: 500)])
            let s3 = try script.api()
            try await s3.objects.remove("k")
            await #expect(throws: Amazon.S3.Failure.refused(nil, .init(404))) { try await s3.objects.remove("k") }
            try await s3.buckets.create()
            await #expect(throws: Amazon.S3.Failure.refused(nil, .init(409))) { try await s3.buckets.create() }
            await #expect(throws: Amazon.S3.Failure.refused(nil, .init(500))) { try await s3.objects.remove("k") }
            await #expect(throws: Amazon.S3.Failure.unreachable) { try await s3.objects.remove("k") }
            #expect(script.seen.withLock { $0.map(\.method) } == ["DELETE", "DELETE", "PUT", "PUT", "DELETE", "DELETE"])
        }

        @Test
        func `an object is written whole and read back whole, and an absent object is refused as not found`() async throws {
            let script = Script([Answer(status: 200), Answer(status: 200, body: [7, 8]), Answer(status: 404), Answer(status: 403)])
            let s3 = try script.api()
            try await s3.objects.write([7, 8].map { Byte($0) }, to: "films/k/0")
            #expect(try await s3.objects.read("films/k/0").map(\.bitPattern) == [7, 8])
            await #expect(throws: Amazon.S3.Failure.refused(nil, .init(404))) { try await s3.objects.read("films/k/1") }
            await #expect(throws: Amazon.S3.Failure.refused(nil, .init(403))) { try await s3.objects.write([], to: "k") }
            #expect(
                script.seen.withLock { $0.first } == Seen(method: "PUT", address: "https://films.store.example/films/k/0", range: nil, signed: true)
            )
        }

        @Test
        func `an upload in parts gives each part's tag, and a finish that answers 200 with an error is refused`() async throws {
            let started = Array("<InitiateMultipartUploadResult><Key>films/k</Key><UploadId>2~abc</UploadId></InitiateMultipartUploadResult>".utf8)
            let failed = Array("<Error><Code>InternalError</Code></Error>".utf8)
            let script = Script([
                Answer(status: 200, body: started),
                Answer(status: 200, fields: ["ETag": "\"tag\""]),
                Answer(status: 200),
                Answer(status: 200),
                Answer(status: 200, body: failed),
                Answer(status: 204),
                Answer(status: 200),
            ])
            let s3 = try script.api()
            let upload = try await s3.uploads.start("films/k")
            #expect(upload == Amazon.S3.Upload(key: "films/k", id: "2~abc"))
            #expect(try await s3.uploads.send([7].map { Byte($0) }, to: upload, part: 1) == "\"tag\"")
            await #expect(throws: Amazon.S3.Failure.unreadable) { try await s3.uploads.send([7].map { Byte($0) }, to: upload, part: 2) }
            try await s3.uploads.finish(upload, tags: ["\"tag\""])
            await #expect(throws: Amazon.S3.Failure.refused(.init(code: "InternalError", message: ""), .init(200))) {
                try await s3.uploads.finish(upload, tags: ["\"tag\""])
            }
            try await s3.uploads.abandon(upload)
            await #expect(throws: Amazon.S3.Failure.unreadable) { try await s3.uploads.start("films/k") }
            #expect(script.seen.withLock { $0.map(\.method) } == ["POST", "PUT", "PUT", "POST", "POST", "DELETE", "POST"])
            #expect(script.seen.withLock { $0[1].address } == "https://films.store.example/films/k?uploadId=2~abc&partNumber=1")
        }
    }
#endif
