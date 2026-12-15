import Amazon_S3
import Coder
import HTTP
import HTTP_Router
import IETF_RFC_9110
import Testing

@Suite
struct `Amazon.S3.Part Tests` {

    static func trip<Part: HTTP.Router.`Protocol`<Value>, Value: Equatable>(
        _ part: Part,
        _ value: Value,
        _ reference: String
    ) throws {
        var request = HTTP.Router.Request(method: .get, target: .asterisk)
        try part.serialize(value, into: &request)
        #expect(request.target.reference == reference)
        #expect(try part.parse(&request) == value)
    }

    @Test
    func `a key path escapes every byte outside the unreserved set, as the signature does, and reads back the key`() throws {
        try Self.trip(Amazon.S3.Key.Path(), Amazon.S3.Key("films/a b+c.mov"), "/films/a%20b%2Bc.mov")
        try Self.trip(Amazon.S3.Key.Path(), Amazon.S3.Key("folder/"), "/folder/")
    }

    @Test
    func `an upload address reads back the key and the upload it prints`() throws {
        try Self.trip(
            Amazon.S3.Upload.Address(),
            Amazon.S3.Upload(key: "films/cut.mov", id: "a.b-c"),
            "/films/cut.mov?uploadId=a.b-c"
        )
    }

    @Test
    func `the bucket root is the empty path`() throws {
        var request = HTTP.Router.Request(method: .put, target: .asterisk)
        try Amazon.S3.Bucket.Root().serialize((), into: &request)
        #expect(request.target.reference == "/")
        try Amazon.S3.Bucket.Root().parse(&request)

        var key = HTTP.Router.Request(method: .put, target: try HTTP.Target("/films"))
        #expect(throws: HTTP.Router.Error.mismatch) { try Amazon.S3.Bucket.Root().parse(&key) }
    }

    @Test
    func `the completion of an upload reads back the tags it prints`() throws {
        var request = HTTP.Router.Request(method: .post, target: .asterisk)
        try Amazon.S3.Upload.Completion().serialize(["\"a\"", "b&c"], into: &request)
        #expect(try Amazon.S3.Upload.Completion().parse(&request) == ["\"a\"", "b&c"])
    }
}
