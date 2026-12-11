public import Byte
public import Coder
public import HTTP
public import HTTP_Router
public import IETF_RFC_9110

extension Amazon.S3 {
    @frozen public struct Content: Sendable {
        public let status: IETF.RFC.`9110`.Status

        public init(_ status: IETF.RFC.`9110`.Status) {
            self.status = status
        }
    }
}

extension Amazon.S3.Content: Coding {
    public typealias Input = HTTP.Router.Response

    public typealias Output = [Byte]

    public typealias Buffer = HTTP.Router.Response

    public typealias Failure = HTTP.Router.Error

    public typealias Body = Never

    public func parse(_ input: inout HTTP.Router.Response) throws(HTTP.Router.Error) -> [Byte] {
        guard input.status == status else { throw .mismatch }
        let bytes = input.content ?? []
        input.content = nil
        return bytes
    }

    public func serialize(_ output: [Byte], into buffer: inout HTTP.Router.Response) throws(HTTP.Router.Error) {
        buffer.status = status
        buffer.content = output
    }
}
