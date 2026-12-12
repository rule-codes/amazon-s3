public import HTTP
import HTTP_Router
public import HTTP_Router_Interface
import IETF_RFC_9110

extension Amazon.S3.Uploads.Abandon: HTTP.Acknowledged {
    public static var route: HTTP.Route<Input> {
        .delete
        Amazon.S3.Upload.Address()
    }
}
