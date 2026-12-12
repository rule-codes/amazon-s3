public import Byte
public import HTTP
public import HTTP_Router_Interface
public import Interface

extension Amazon.S3 {
    @Interface(inputConformances: ["Swift.Hashable", "Swift.Sendable"])
    @frozen public struct Uploads: Uploads.Interface, Sendable {
        public protocol Interface {
            func start(_ key: Amazon.S3.Key) async throws(Amazon.S3.Failure) -> Amazon.S3.Upload
            func send(_ bytes: [Byte], to upload: Amazon.S3.Upload, part number: Int) async throws(Amazon.S3.Failure) -> String
            func finish(_ upload: Amazon.S3.Upload, tags: [String]) async throws(Amazon.S3.Failure)
            func abandon(_ upload: Amazon.S3.Upload) async throws(Amazon.S3.Failure)
        }
    }
}

extension Amazon.S3.Uploads: HTTP.Interface {}
