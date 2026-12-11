public import HTTP
public import HTTP_Router_Interface
public import Interface

extension Amazon.S3 {
    @Interface(inputConformances: ["Swift.Hashable", "Swift.Sendable"])
    @frozen public struct Buckets: Buckets.Interface, Sendable {
        public protocol Interface {
            func create() async throws(Amazon.S3.Failure)
        }
    }
}

extension Amazon.S3.Buckets: HTTP.Interface {}
