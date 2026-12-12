public import HTTP
import HTTP_Router
public import HTTP_Router_Interface
public import HTTP_Router_Reply
import IETF_RFC_9110

extension Amazon.S3.Uploads.Start: HTTP.Operation {
    public static var route: HTTP.Route<Input> {
        .post
        Amazon.S3.Key.Path()
        HTTP.Query.Pair("uploads", "")
    }

    public static var reply: HTTP.Reply.Answer<Amazon.S3.Upload.Initiation, Amazon.S3.Failure.Refusal> {
        .init(Amazon.S3.Upload.Initiation(), or: Amazon.S3.Failure.refusal)
    }
}
