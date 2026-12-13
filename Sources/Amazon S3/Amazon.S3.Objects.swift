public import Byte
public import Cardinal
public import HTTP
public import HTTP_Router_Interface
public import Interface

extension Amazon.S3 {
    @Interface(inputConformances: ["Swift.Hashable", "Swift.Sendable"])
    @frozen public struct Objects: Objects.Interface, Sendable {
        public protocol Interface {
            func write(_ bytes: [Byte], to key: Amazon.S3.Key) async throws(Amazon.S3.Failure)
            func slice(_ key: Amazon.S3.Key, range: Amazon.S3.Range) async throws(Amazon.S3.Failure) -> [Byte]
            func read(_ key: Amazon.S3.Key) async throws(Amazon.S3.Failure) -> [Byte]
            func size(of key: Amazon.S3.Key) async throws(Amazon.S3.Failure) -> Cardinal
            func remove(_ key: Amazon.S3.Key) async throws(Amazon.S3.Failure)
        }
    }
}

extension Amazon.S3.Objects: HTTP.Interface {}
