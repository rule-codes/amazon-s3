public import HTTP
import HTTP_Router
public import HTTP_Router_Interface
import IETF_RFC_9110

extension Amazon.S3.Buckets.Create: HTTP.Acknowledged {
    public static var route: HTTP.Route<Input> {
        .put
        Amazon.S3.Bucket.Root()
    }
}
