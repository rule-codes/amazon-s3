#if HTTPClient
    import Amazon_S3
    import Amazon_S3_HTTP_Client
    import Amazon_S3_Test_Support
    import Amazon_Signature
    import Byte
    import HTTP
    import HTTP_Client
    import HTTP_Client_Interface
    import HTTP_Router
    import HTTP_Router_Interface
    import IETF_RFC_1123
    import IETF_RFC_9110
    import Synchronization
    import Testing

    extension Amazon.S3.Bucket {
        @Suite
        struct Test {
            @Suite
            struct Integration {}
        }
    }

    extension Amazon.S3.Bucket.Test {
        static let credential = Amazon.Signature.Credential(id: "AKIAIOSFODNN7EXAMPLE", secret: "wJalrXUtnFEMI/K7MDENG/bPxRfiCYEXAMPLEKEY")

        static var bucket: Amazon.S3.Bucket {
            get throws(IETF.RFC.`1123`.Domain.Error) { Amazon.S3.Bucket(name: "examplebucket", host: try IETF.RFC.`1123`.Domain("s3.amazonaws.com")) }
        }

        static func api(_ held: Amazon.S3.Holding, record: @escaping @Sendable (HTTP.Router.Request) -> Void) throws(IETF.RFC.`1123`.Domain.Error) -> Amazon.S3.API {
            let fake = Amazon.S3.API.served(.holding(held))
            let network = HTTP.Client.answered { request in
                record(request)
                return await fake(request)
            }
            return Amazon.S3.API(over: Amazon.S3.client(bucket: try bucket, credential: credential, now: { 1_369_353_600 }, over: network))
        }
    }

    extension Amazon.S3.Bucket.Test.Integration {
        typealias Test = Amazon.S3.Bucket.Test

        @Test
        func `the client writes, reads, sizes and removes an object in the bucket over the fake`() async throws {
            let held = Amazon.S3.Holding()
            let asked = Mutex<[HTTP.Router.Request]>([])
            let s3 = try Test.api(held, record: { request in asked.withLock { $0.append(request) } })

            try await s3.buckets.create()
            try await s3.objects.write(bytes("Welcome to Amazon S3."), to: "films/a film.txt")
            #expect(text(try await s3.objects.read("films/a film.txt")) == "Welcome to Amazon S3.")
            #expect(text(try await s3.objects.slice("films/a film.txt", range: .init(offset: 11, count: 6))) == "Amazon")
            #expect(try await s3.objects.size(of: "films/a film.txt") == 21)
            try await s3.objects.remove("films/a film.txt")
            #expect(await held.objects.isEmpty)

            let targets = asked.withLock { $0.map(\.target.reference) }
            #expect(
                targets == [
                    "https://examplebucket.s3.amazonaws.com/",
                    "https://examplebucket.s3.amazonaws.com/films/a%20film.txt",
                    "https://examplebucket.s3.amazonaws.com/films/a%20film.txt",
                    "https://examplebucket.s3.amazonaws.com/films/a%20film.txt",
                    "https://examplebucket.s3.amazonaws.com/films/a%20film.txt",
                    "https://examplebucket.s3.amazonaws.com/films/a%20film.txt",
                ]
            )
        }

        @Test
        func `a range of Amazon's own example object is signed with Amazon's published signature`() async throws {
            let asked = Mutex<[HTTP.Router.Request]>([])
            let s3 = try Test.api(Amazon.S3.Holding(objects: ["test.txt": bytes("0123456789abc")]), record: { request in asked.withLock { $0.append(request) } })

            #expect(text(try await s3.objects.slice("test.txt", range: .init(offset: 0, count: 10))) == "0123456789")

            let request = try #require(asked.withLock { $0.first })
            #expect(request.headers[.init(unchecked: "x-amz-date")].first?.text == "20130524T000000Z")
            #expect(request.headers[.init(unchecked: "x-amz-content-sha256")].first?.text == Amazon.Signature.empty)
            #expect(
                request.headers[.authorization].first?.text
                    == "AWS4-HMAC-SHA256 Credential=AKIAIOSFODNN7EXAMPLE/20130524/us-east-1/s3/aws4_request, "
                    + "SignedHeaders=host;range;x-amz-content-sha256;x-amz-date, "
                    + "Signature=f0e8bdb87c964420e857bd35b5d6ed310bd44f0170aba48dd91039c6036bdb41"
            )
        }

        @Test
        func `a write is signed over the digest of its bytes`() async throws {
            let asked = Mutex<[HTTP.Router.Request]>([])
            let s3 = try Test.api(Amazon.S3.Holding(), record: { request in asked.withLock { $0.append(request) } })

            try await s3.objects.write(bytes("Welcome to Amazon S3."), to: "test$file.text")

            let request = try #require(asked.withLock { $0.first })
            #expect(request.target.reference == "https://examplebucket.s3.amazonaws.com/test%24file.text")
            #expect(
                request.headers[.init(unchecked: "x-amz-content-sha256")].first?.text
                    == "44ce7dd67c959e0d3524ffac1771dfbba87d2b6b4b4e99e42034a8b803f8b072"
            )
        }
    }
#endif
