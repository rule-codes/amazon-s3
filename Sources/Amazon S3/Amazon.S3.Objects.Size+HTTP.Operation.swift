public import HTTP
import HTTP_Router
public import HTTP_Router_Interface
public import HTTP_Router_Reply
import IETF_RFC_9110

extension Amazon.S3.Objects.Size: HTTP.Operation {
    public static var route: HTTP.Route<Input> {
        .head
        Amazon.S3.Key.Path()
    }

    public static var reply: HTTP.Reply.Answer<Amazon.S3.Length, Amazon.S3.Failure.Refusal> {
        .init(Amazon.S3.Length(), or: Amazon.S3.Failure.refusal)
    }
}
