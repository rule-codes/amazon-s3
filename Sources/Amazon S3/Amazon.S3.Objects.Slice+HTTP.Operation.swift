public import HTTP
import HTTP_Router
public import HTTP_Router_Interface
public import HTTP_Router_Reply
import IETF_RFC_9110

extension Amazon.S3.Objects.Slice: HTTP.Operation {
    public static var route: HTTP.Route<Input> {
        .get
        Amazon.S3.Key.Path()
        HTTP.Header.Field<HTTP.Router.Request, Amazon.S3.Range>(Amazon.S3.Range.field)
    }

    public static var reply: HTTP.Reply.Answer<Amazon.S3.Content, Amazon.S3.Failure.Refusal> {
        .init(Amazon.S3.Content(.partialContent), or: Amazon.S3.Failure.refusal)
    }
}
