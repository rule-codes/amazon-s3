public import Cardinal
public import Coder
public import HTTP
public import HTTP_Router
public import IETF_RFC_9110

extension Amazon.S3 {
    @frozen public struct Length: Sendable {
        public init() {}
    }
}

extension Amazon.S3.Length {
    public static var field: IETF.RFC.`9110`.Field.Name { .init(unchecked: "Content-Length") }
}

extension Amazon.S3.Length: Coding {
    public typealias Input = HTTP.Router.Response

    public typealias Output = Cardinal

    public typealias Buffer = HTTP.Router.Response

    public typealias Failure = HTTP.Router.Error

    public typealias Body = Never

    public func parse(_ input: inout HTTP.Router.Response) throws(HTTP.Router.Error) -> Cardinal {
        guard input.status.isSuccessful else { throw .mismatch }
        guard let size = input.headers[Self.field].first.flatMap({ UInt($0.text) }) else { throw .malformed }
        input.headers.remove(Self.field)
        input.content = nil
        return Cardinal(size)
    }

    public func serialize(_ output: Cardinal, into buffer: inout HTTP.Router.Response) throws(HTTP.Router.Error) {
        buffer.status = .ok
        buffer.headers.remove(Self.field)
        buffer.headers.append(HTTP.Field(name: Self.field, value: .init(unchecked: output.description)))
        buffer.content = nil
    }
}
