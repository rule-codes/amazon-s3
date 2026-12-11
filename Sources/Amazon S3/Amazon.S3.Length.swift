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

    public typealias Output = Int

    public typealias Buffer = HTTP.Router.Response

    public typealias Failure = HTTP.Router.Error

    public typealias Body = Never

    public func parse(_ input: inout HTTP.Router.Response) throws(HTTP.Router.Error) -> Int {
        guard input.status.isSuccessful else { throw .mismatch }
        guard let size = input.headers[Self.field].first.flatMap({ Int($0.text) }), size >= 0 else { throw .malformed }
        input.headers.remove(Self.field)
        input.content = nil
        return size
    }

    public func serialize(_ output: Int, into buffer: inout HTTP.Router.Response) throws(HTTP.Router.Error) {
        buffer.status = .ok
        buffer.headers.remove(Self.field)
        buffer.headers.append(HTTP.Field(name: Self.field, value: .init(unchecked: String(output))))
        buffer.content = nil
    }
}
