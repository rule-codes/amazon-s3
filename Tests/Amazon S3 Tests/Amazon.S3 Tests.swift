import Amazon_S3
import Amazon_Signature
import IETF_RFC_1123
import Testing

@Suite
struct `Amazon.S3 Tests` {
    static let credential = Amazon.Signature.Credential(id: "AKIAIOSFODNN7EXAMPLE", secret: "wJalrXUtnFEMI/K7MDENG/bPxRfiCYEXAMPLEKEY")
    static let moment = Amazon.Signature.Moment(epoch: .seconds(1_369_353_600))
    static var bucket: Amazon.S3.Bucket {
        get throws(IETF.RFC.`1123`.Domain.Error) { Amazon.S3.Bucket(name: "examplebucket", host: try IETF.RFC.`1123`.Domain("s3.amazonaws.com")) }
    }

    @Test
    func `a ticket carries a policy for one key and one size, signed as another implementation signs it`() throws {
        let ticket = Amazon.S3.Ticket(
            for: "films/a \"film\", (4-5).mp4",
            size: 150_000_000,
            in: Amazon.S3.Bucket(name: "films", host: try IETF.RFC.`1123`.Domain("store.example")),
            redirect: "https://example.org/back?a=b&c=",
            expiry: Amazon.Signature.Moment(epoch: .seconds(1_369_353_600 + 1_800)),
            at: Self.moment,
            credential: Self.credential
        )
        #expect(ticket.address == "https://films.store.example/")
        #expect(ticket.fields.map(\.name) == ["key", "success_action_redirect", "x-amz-algorithm", "x-amz-credential", "x-amz-date", "policy", "x-amz-signature"])
        #expect(ticket.fields[3].value == "AKIAIOSFODNN7EXAMPLE/20130524/us-east-1/s3/aws4_request")
        #expect(
            ticket.fields[5].value
                == "eyJleHBpcmF0aW9uIjoiMjAxMy0wNS0yNFQwMDozMDowMFoiLCJjb25kaXRpb25zIjpbeyJidWNrZXQiOiJmaWxtcyJ9LHsia2V5IjoiZmlsbXMvYSBcImZpbG1cIiwgKDQtNSkubXA0In0seyJzdWNjZXNzX2FjdGlvbl9yZWRpcmVjdCI6Imh0dHBzOi8vZXhhbXBsZS5vcmcvYmFjaz9hPWImYz0ifSxbImNvbnRlbnQtbGVuZ3RoLXJhbmdlIiwxNTAwMDAwMDAsMTUwMDAwMDAwXSx7IngtYW16LWFsZ29yaXRobSI6IkFXUzQtSE1BQy1TSEEyNTYifSx7IngtYW16LWNyZWRlbnRpYWwiOiJBS0lBSU9TRk9ETk43RVhBTVBMRS8yMDEzMDUyNC91cy1lYXN0LTEvczMvYXdzNF9yZXF1ZXN0In0seyJ4LWFtei1kYXRlIjoiMjAxMzA1MjRUMDAwMDAwWiJ9XX0="
        )
        #expect(ticket.fields[6].value == "77b60b9ccb70094cbeff97d245dd72e710d349bbeb41724e438c5c5fb210c00e")
    }

    @Test
    func `a link to an object is Amazon's own example, with Amazon's signature`() throws {
        let link = Amazon.S3.Link(to: "test.txt", in: try Self.bucket, lasting: .seconds(86_400), at: Self.moment, credential: Self.credential)
        #expect(
            link.address
                == "https://examplebucket.s3.amazonaws.com/test.txt?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIAIOSFODNN7EXAMPLE%2F20130524%2Fus-east-1%2Fs3%2Faws4_request&X-Amz-Date=20130524T000000Z&X-Amz-Expires=86400&X-Amz-SignedHeaders=host&X-Amz-Signature=aeeed9bbccd4d02ee5c0109b86d86835f995330da4c265957d157751f604d404"
        )
    }
}
