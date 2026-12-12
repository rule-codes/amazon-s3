public import HTTP
public import HTTP_Router_Interface
public import Interface

extension Amazon.S3 {
    @Interface
    @frozen public struct API: API.Interface, Sendable {
        public protocol Interface {
            var uploads: Amazon.S3.Uploads { get }
            var objects: Amazon.S3.Objects { get }
            var buckets: Amazon.S3.Buckets { get }
        }
    }
}

extension Amazon.S3.API: HTTP.Interface {}
