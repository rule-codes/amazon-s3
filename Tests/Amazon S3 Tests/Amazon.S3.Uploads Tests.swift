import Amazon_S3
import Amazon_S3_Test_Support
import Byte
import HTTP
import HTTP_Router
import HTTP_Router_Interface
import IETF_RFC_9110
import Interface
import Testing

extension Amazon.S3.Uploads {
    @Suite
    struct Test {
        @Suite
        struct Unit {}

        @Suite
        struct Integration {}
    }
}

extension Amazon.S3.Uploads.Test.Unit {
    static let upload = Amazon.S3.Upload(key: "films/a film.mp4", id: "VXBsb2FkIElE.x~y")

    @Test
    func `an upload is started with a POST of its key and the query uploads`() throws {
        let call = Amazon.S3.API.Call.uploads(.start("films/a film.mp4"))
        let request = try Amazon.S3.API.router.request(for: call)

        #expect(request.method == .post)
        #expect(request.target.reference == "/films/a%20film.mp4?uploads=")
        #expect(try Amazon.S3.API.Laws.reads(call))
    }

    @Test
    func `a part is sent with a PUT of its bytes, its upload and its number`() throws {
        let call = Amazon.S3.API.Call.uploads(.send(bytes("part"), to: Self.upload, part: 2))
        let request = try Amazon.S3.API.router.request(for: call)

        #expect(request.method == .put)
        #expect(request.target.reference == "/films/a%20film.mp4?uploadId=VXBsb2FkIElE.x~y&partNumber=2")
        #expect(text(request.content) == "part")
        #expect(try Amazon.S3.API.Laws.reads(call))
    }

    @Test
    func `an upload is finished with a POST of its parts' tags in order`() throws {
        let call = Amazon.S3.API.Call.uploads(.finish(Self.upload, tags: ["\"a&1\"", "\"b2\""]))
        let request = try Amazon.S3.API.router.request(for: call)

        #expect(request.method == .post)
        #expect(request.target.reference == "/films/a%20film.mp4?uploadId=VXBsb2FkIElE.x~y")
        #expect(
            text(request.content)
                == "<CompleteMultipartUpload><Part><PartNumber>1</PartNumber><ETag>&quot;a&amp;1&quot;</ETag></Part>"
                + "<Part><PartNumber>2</PartNumber><ETag>&quot;b2&quot;</ETag></Part></CompleteMultipartUpload>"
        )
        #expect(try Amazon.S3.API.Laws.reads(call))
    }

    @Test
    func `an upload is abandoned with a DELETE of its key and id`() throws {
        let call = Amazon.S3.API.Call.uploads(.abandon(Self.upload))
        let request = try Amazon.S3.API.router.request(for: call)

        #expect(request.method == .delete)
        #expect(request.target.reference == "/films/a%20film.mp4?uploadId=VXBsb2FkIElE.x~y")
        #expect(try Amazon.S3.API.Laws.reads(call))
    }

    @Test
    func `a write and a removal are not read as calls of an upload`() throws {
        #expect(try Amazon.S3.API.Laws.reads(.objects(.write(bytes("hello"), to: "a"))))
        #expect(try Amazon.S3.API.Laws.reads(.objects(.remove("a"))))
    }
}

extension Amazon.S3.Uploads.Test.Integration {
    @Test
    func `an object is written in parts and joined in the order of their tags`() async throws {
        let held = Amazon.S3.Holding()
        let api = Amazon.S3.API(sending: Amazon.S3.API.served(.holding(held)))

        let upload = try await api.uploads.start("films/a.mp4")
        #expect(upload.key == "films/a.mp4")
        let first = try await api.uploads.send(bytes("Hello, "), to: upload, part: 1)
        let second = try await api.uploads.send(bytes("world"), to: upload, part: 2)
        try await api.uploads.finish(upload, tags: [first, second])

        #expect(text(try await api.objects.read("films/a.mp4")) == "Hello, world")
    }

    @Test
    func `an abandoned upload is gone, and a second abandon is refused as not found`() async throws {
        let held = Amazon.S3.Holding()
        let api = Amazon.S3.API(sending: Amazon.S3.API.served(.holding(held)))

        let upload = try await api.uploads.start("films/a.mp4")
        _ = try await api.uploads.send(bytes("Hello"), to: upload, part: 1)
        try await api.uploads.abandon(upload)

        await #expect(throws: Amazon.S3.Failure.refused(.init(code: "NoSuchUpload", message: "The specified upload does not exist."), .notFound)) {
            try await api.uploads.abandon(upload)
        }
        #expect(await held.objects.isEmpty)
    }

    @Test
    func `an error that S3 sends with a 200 when it finishes is a refusal`() async {
        let api = Amazon.S3.API(sending: { _ in
            var response = HTTP.Router.Response(status: .ok)
            response.content = bytes("<Error><Code>InternalError</Code><Message>We encountered an internal error.</Message></Error>")
            return response
        })

        await #expect(throws: Amazon.S3.Failure.refused(.init(code: "InternalError", message: "We encountered an internal error."), .ok)) {
            try await api.uploads.finish(Amazon.S3.Upload(key: "a", id: "1"), tags: ["\"t\""])
        }
    }

    @Test
    func `the fake refuses a part of an unknown upload as the implementation does`() async throws {
        let held = Amazon.S3.Holding()
        let api = Amazon.S3.API.holding(held)
        let uploads = Interface.Path<Amazon.S3.API, Amazon.S3.API>.root.appending(Amazon.S3.API.Structure.uploads.self)
        let gone = Amazon.S3.Upload(key: "a", id: "gone")

        #expect(await Amazon.S3.API.Laws.answers(Amazon.S3.Uploads.Send.self, .init(bytes("x"), to: gone, part: 1), at: uploads, as: api))
    }
}
