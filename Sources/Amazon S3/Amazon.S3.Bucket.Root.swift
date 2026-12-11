public import Coder
public import HTTP
public import HTTP_Router
import IETF_RFC_3986
public import IETF_RFC_9110

extension Amazon.S3.Bucket {
    @frozen public struct Root: Sendable, Hashable {
        public init() {}
    }
}

extension Amazon.S3.Bucket.Root: Coding {
    public typealias Input = HTTP.Router.Request

    public typealias Output = Void

    public typealias Buffer = HTTP.Router.Request

    public typealias Failure = HTTP.Router.Error

    public typealias Body = Never

    public func parse(_ input: inout HTTP.Router.Request) throws(HTTP.Router.Error) {
        switch input.target {
        case .origin(let path, let query):
            guard path.segments.allSatisfy(\.isEmpty) else { throw .mismatch }
            input.target = .origin(path: try Amazon.S3.Key.Path.path([]), query: query)

        case .resource(let uri):
            guard (uri.path?.segments ?? []).allSatisfy(\.isEmpty) else { throw .mismatch }
            input.target = .origin(path: try Amazon.S3.Key.Path.path([]), query: uri.query)

        case .asterisk, .authority:
            throw .mismatch
        }
    }

    public func serialize(_ output: Void, into buffer: inout HTTP.Router.Request) throws(HTTP.Router.Error) {
        buffer.target = .origin(path: try Amazon.S3.Key.Path.path([]), query: nil)
    }
}
