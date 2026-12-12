public import HTTP
import HTTP_Router
public import HTTP_Router_Interface
public import HTTP_Router_Reply
import IETF_RFC_9110

extension Amazon.S3.Uploads.Send: HTTP.Operation {
    public static var route: HTTP.Route<Input> {
        .put
        HTTP.Body.Bytes()
        Amazon.S3.Upload.Address()
        HTTP.Query.Field<Int>("partNumber")
    }

    public static var reply: HTTP.Reply.Answer<Amazon.S3.Upload.Receipt, Amazon.S3.Failure.Refusal> {
        .init(Amazon.S3.Upload.Receipt(), or: Amazon.S3.Failure.refusal)
    }
}
