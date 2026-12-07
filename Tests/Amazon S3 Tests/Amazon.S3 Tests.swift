import Amazon_S3
import Amazon_Signature
import Testing

@Suite
struct `Amazon.S3 Tests` {
    static let credential = Amazon.Signature.Credential(id: "AKIAIOSFODNN7EXAMPLE", secret: "wJalrXUtnFEMI/K7MDENG/bPxRfiCYEXAMPLEKEY")
    static let moment = Amazon.Signature.Moment(seconds: 1_369_353_600)
    static let bucket = Amazon.S3.Bucket(name: "examplebucket", host: "s3.amazonaws.com")

    @Test
    func `reading a range of an object is Amazon's own example, with Amazon's signature`() {
        let message = Amazon.S3.Message.read("test.txt", from: 0, count: 10, in: Self.bucket, at: Self.moment, credential: Self.credential)
        #expect(message.method == "GET" && message.address == "https://examplebucket.s3.amazonaws.com/test.txt")
        #expect(message.headers.first { $0.name == "Range" }?.value == "bytes=0-9")
        #expect(message.headers.first { $0.name == "x-amz-date" }?.value == "20130524T000000Z")
        #expect(
            message.headers.last?.value.hasSuffix("Signature=f0e8bdb87c964420e857bd35b5d6ed310bd44f0170aba48dd91039c6036bdb41") == true
        )
    }

    @Test
    func `a key with spaces, commas and brackets is escaped in the address and keeps its slashes`() {
        let message = Amazon.S3.Message.size(of: "films/a film, (4-5).mp4", in: Self.bucket, at: Self.moment, credential: Self.credential)
        #expect(message.method == "HEAD" && message.address == "https://examplebucket.s3.amazonaws.com/films/a%20film%2C%20%284-5%29.mp4")
        #expect(Amazon.S3.Message.removal(of: "a", in: Self.bucket, at: Self.moment, credential: Self.credential).method == "DELETE")
        #expect(Amazon.S3.Message.creation(of: Self.bucket, at: Self.moment, credential: Self.credential).address == "https://examplebucket.s3.amazonaws.com/")
    }

    @Test
    func `a ticket carries a policy for one key and one size, signed as another implementation signs it`() {
        let ticket = Amazon.S3.Ticket(
            for: "films/a \"film\", (4-5).mp4",
            size: 150_000_000,
            in: Amazon.S3.Bucket(name: "films", host: "store.example"),
            redirect: "https://example.org/back?a=b&c=",
            expiry: Amazon.Signature.Moment(seconds: 1_369_353_600 + 1_800),
            at: Self.moment,
            credential: Self.credential
        )
        #expect(ticket.address == "https://films.store.example/")
        #expect(ticket.fields.map(\.name) == ["key", "success_action_redirect", "x-amz-algorithm", "x-amz-credential", "x-amz-date", "policy", "x-amz-signature"])
        #expect(ticket.fields[3].value == "AKIAIOSFODNN7EXAMPLE/20130524/us-east-1/s3/aws4_request")
        #expect(ticket.fields[5].value == "eyJleHBpcmF0aW9uIjoiMjAxMy0wNS0yNFQwMDozMDowMFoiLCJjb25kaXRpb25zIjpbeyJidWNrZXQiOiJmaWxtcyJ9LHsia2V5IjoiZmlsbXMvYSBcImZpbG1cIiwgKDQtNSkubXA0In0seyJzdWNjZXNzX2FjdGlvbl9yZWRpcmVjdCI6Imh0dHBzOi8vZXhhbXBsZS5vcmcvYmFjaz9hPWImYz0ifSxbImNvbnRlbnQtbGVuZ3RoLXJhbmdlIiwxNTAwMDAwMDAsMTUwMDAwMDAwXSx7IngtYW16LWFsZ29yaXRobSI6IkFXUzQtSE1BQy1TSEEyNTYifSx7IngtYW16LWNyZWRlbnRpYWwiOiJBS0lBSU9TRk9ETk43RVhBTVBMRS8yMDEzMDUyNC91cy1lYXN0LTEvczMvYXdzNF9yZXF1ZXN0In0seyJ4LWFtei1kYXRlIjoiMjAxMzA1MjRUMDAwMDAwWiJ9XX0=")
        #expect(ticket.fields[6].value == "77b60b9ccb70094cbeff97d245dd72e710d349bbeb41724e438c5c5fb210c00e")
    }

    @Test
    func `a link to an object is Amazon's own example, with Amazon's signature`() {
        let link = Amazon.S3.Link(to: "test.txt", in: Self.bucket, lasting: 86_400, at: Self.moment, credential: Self.credential)
        #expect(
            link.address
                == "https://examplebucket.s3.amazonaws.com/test.txt?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIAIOSFODNN7EXAMPLE%2F20130524%2Fus-east-1%2Fs3%2Faws4_request&X-Amz-Date=20130524T000000Z&X-Amz-Expires=86400&X-Amz-SignedHeaders=host&X-Amz-Signature=aeeed9bbccd4d02ee5c0109b86d86835f995330da4c265957d157751f604d404"
        )
    }

    @Test
    func `an upload in parts starts, takes numbered parts, and is finished with their tags or abandoned`() {
        let upload = Amazon.S3.Upload(key: "films/a", reply: "<InitiateMultipartUploadResult><UploadId>2~abc</UploadId></InitiateMultipartUploadResult>")
        #expect(upload == Amazon.S3.Upload(key: "films/a", id: "2~abc"))
        #expect(Amazon.S3.Upload(key: "films/a", reply: "<Error>no</Error>") == nil)
        guard let upload else { return }
        let start = Amazon.S3.Message.start("films/a", in: Self.bucket, at: Self.moment, credential: Self.credential)
        #expect(start.method == "POST" && start.address == "https://examplebucket.s3.amazonaws.com/films/a?uploads=")
        let part = Amazon.S3.Message.part(2, of: upload, payload: Amazon.Signature.empty, in: Self.bucket, at: Self.moment, credential: Self.credential)
        #expect(part.method == "PUT" && part.address == "https://examplebucket.s3.amazonaws.com/films/a?partNumber=2&uploadId=2~abc")
        let finish = Amazon.S3.Message.finish(upload, payload: Amazon.Signature.empty, in: Self.bucket, at: Self.moment, credential: Self.credential)
        #expect(finish.method == "POST" && finish.address == "https://examplebucket.s3.amazonaws.com/films/a?uploadId=2~abc")
        #expect(Amazon.S3.Message.abandon(upload, in: Self.bucket, at: Self.moment, credential: Self.credential).method == "DELETE")
        #expect(
            Amazon.S3.Upload.completion(of: ["\"a\"", "\"b\""])
                == "<CompleteMultipartUpload><Part><PartNumber>1</PartNumber><ETag>&quot;a&quot;</ETag></Part><Part><PartNumber>2</PartNumber><ETag>&quot;b&quot;</ETag></Part></CompleteMultipartUpload>"
        )
        #expect(Amazon.S3.Upload.refused("<Error><Code>InternalError</Code></Error>") && !Amazon.S3.Upload.refused("<CompleteMultipartUploadResult/>"))
    }
}
