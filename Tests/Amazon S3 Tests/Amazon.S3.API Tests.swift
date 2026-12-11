import Amazon_S3
import Amazon_S3_Test_Support
import Byte
import HTTP
import HTTP_Router
import HTTP_Router_Interface
import IETF_RFC_9110
import Interface
import Testing

extension Amazon.S3.API {
    @Suite
    struct Test {
        @Suite
        struct Unit {}

        @Suite
        struct Integration {}
    }
}

extension Amazon.S3.API.Test.Unit {
    @Test
    func `an object is written with a PUT of its bytes to its key`() throws {
        let call = Amazon.S3.API.Call.objects(.write(bytes("hello"), to: "films/a film, (4-5).mp4"))
        let request = try Amazon.S3.API.router.request(for: call)

        #expect(request.method == .put)
        #expect(request.target.reference == "/films/a%20film%2C%20%284-5%29.mp4")
        #expect(text(request.content) == "hello")
        #expect(try Amazon.S3.API.Laws.reads(call))
    }

    @Test
    func `an object is read whole with a GET of its key`() throws {
        let call = Amazon.S3.API.Call.objects(.read("films/a.mp4"))
        let request = try Amazon.S3.API.router.request(for: call)

        #expect(request.method == .get)
        #expect(request.target.reference == "/films/a.mp4")
        #expect(request.headers[Amazon.S3.Range.field].isEmpty)
        #expect(try Amazon.S3.API.Laws.reads(call))
    }

    @Test
    func `a range of an object is read with a GET and a Range field`() throws {
        let call = Amazon.S3.API.Call.objects(.slice("test.txt", range: .init(offset: 5, count: 10)))
        let request = try Amazon.S3.API.router.request(for: call)

        #expect(request.method == .get)
        #expect(request.target.reference == "/test.txt")
        #expect(request.headers[Amazon.S3.Range.field].first?.text == "bytes=5-14")
        #expect(try Amazon.S3.API.Laws.reads(call))
    }

    @Test
    func `the size of an object is asked with a HEAD of its key`() throws {
        let call = Amazon.S3.API.Call.objects(.size(of: "films/a.mp4"))
        let request = try Amazon.S3.API.router.request(for: call)

        #expect(request.method == .head)
        #expect(request.target.reference == "/films/a.mp4")
        #expect(try Amazon.S3.API.Laws.reads(call))
    }

    @Test
    func `an object is removed with a DELETE of its key`() throws {
        let call = Amazon.S3.API.Call.objects(.remove("films/a.mp4"))
        let request = try Amazon.S3.API.router.request(for: call)

        #expect(request.method == .delete)
        #expect(request.target.reference == "/films/a.mp4")
        #expect(try Amazon.S3.API.Laws.reads(call))
    }

    @Test
    func `a bucket is made with a PUT of the bucket's root`() throws {
        let call = Amazon.S3.API.Call.buckets(.create())
        let request = try Amazon.S3.API.router.request(for: call)

        #expect(request.method == .put)
        #expect(request.target.reference == "/")
        #expect(request.content == nil)
        #expect(try Amazon.S3.API.Laws.reads(call))
    }

    @Test
    func `a range is read from and written as the bytes of its first and last byte`() {
        #expect(Amazon.S3.Range("bytes=0-9") == Amazon.S3.Range(offset: 0, count: 10))
        #expect(Amazon.S3.Range("bytes=9-0") == nil)
        #expect(Amazon.S3.Range("0-9") == nil)
    }
}

extension Amazon.S3.API.Test.Integration {
    @Test
    func `the fake answers each call as the implementation does`() async {
        let held = Amazon.S3.Holding(objects: ["a": bytes("hello")])
        let api = Amazon.S3.API.holding(held)
        let objects = Interface.Path<Amazon.S3.API, Amazon.S3.API>.root.appending(Amazon.S3.API.Structure.objects.self)

        #expect(await Amazon.S3.API.Laws.answers(Amazon.S3.Objects.Read.self, .init("a"), at: objects, as: api))
        #expect(await Amazon.S3.API.Laws.answers(Amazon.S3.Objects.Read.self, .init("gone"), at: objects, as: api))
        #expect(await Amazon.S3.API.Laws.answers(Amazon.S3.Objects.Slice.self, .init("a", range: .init(offset: 1, count: 3)), at: objects, as: api))
        #expect(await Amazon.S3.API.Laws.answers(Amazon.S3.Objects.Size.self, .init(of: "a"), at: objects, as: api))
        #expect(await Amazon.S3.API.Laws.answers(Amazon.S3.Objects.Size.self, .init(of: "gone"), at: objects, as: api))
    }

    @Test
    func `a refusal is read with S3's code and message and its status`() async {
        let api = Amazon.S3.API(sending: Amazon.S3.API.served(.holding(Amazon.S3.Holding())))

        await #expect(throws: Amazon.S3.Failure.refused(.init(code: "NoSuchKey", message: "The specified key does not exist."), .notFound)) {
            try await api.objects.read("gone")
        }
        await #expect(throws: Amazon.S3.Failure.refused(nil, .notFound)) {
            try await api.objects.size(of: "gone")
        }
    }
}
