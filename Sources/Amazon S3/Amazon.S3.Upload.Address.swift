public import Coder
public import HTTP
public import HTTP_Router
public import IETF_RFC_9110

extension Amazon.S3.Upload {
    @frozen public struct Address: Sendable, Hashable {
        public init() {}
    }
}

extension Amazon.S3.Upload.Address: Coding {
    public typealias Input = HTTP.Router.Request

    public typealias Output = Amazon.S3.Upload

    public typealias Buffer = HTTP.Router.Request

    public typealias Failure = HTTP.Router.Error

    public typealias Body = Never

    public func parse(_ input: inout HTTP.Router.Request) throws(HTTP.Router.Error) -> Amazon.S3.Upload {
        let key = try Amazon.S3.Key.Path().parse(&input)
        let id = try Self.id.parse(&input)
        return Amazon.S3.Upload(key: key.rawValue, id: id)
    }

    public func serialize(_ output: Amazon.S3.Upload, into buffer: inout HTTP.Router.Request) throws(HTTP.Router.Error) {
        guard let key = Amazon.S3.Key(output.key) else { throw .unprintable }
        try Amazon.S3.Key.Path().serialize(key, into: &buffer)
        try Self.id.serialize(output.id, into: &buffer)
    }

    static var id: HTTP.Query.Field<String> { .init("uploadId") }
}
