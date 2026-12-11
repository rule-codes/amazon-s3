public import HTTP
import HTTP_Router
public import HTTP_Router_Interface
import IETF_RFC_9110

extension Amazon.S3.Objects.Write: HTTP.Acknowledged {
    public static var route: HTTP.Route<Input> {
        .put
        HTTP.Body.Bytes()
        Amazon.S3.Key.Path()
    }
}
