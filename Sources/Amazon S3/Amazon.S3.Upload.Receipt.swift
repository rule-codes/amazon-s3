public import Coder
public import HTTP
public import HTTP_Router
public import IETF_RFC_9110

extension Amazon.S3.Upload {
    @frozen public struct Receipt: Sendable {
        public init() {}
    }
}

extension Amazon.S3.Upload.Receipt {
    public static var field: IETF.RFC.`9110`.Field.Name { .init(unchecked: "ETag") }
}

extension Amazon.S3.Upload.Receipt: Coding {
    public typealias Input = HTTP.Router.Response

    public typealias Output = String

    public typealias Buffer = HTTP.Router.Response

    public typealias Failure = HTTP.Router.Error

    public typealias Body = Never

    public func parse(_ input: inout HTTP.Router.Response) throws(HTTP.Router.Error) -> String {
        guard input.status.isSuccessful else { throw .mismatch }
        guard let tag = input.headers[Self.field].first?.text, !tag.isEmpty else { throw .malformed }
        input.headers.remove(Self.field)
        input.content = nil
        return tag
    }

    public func serialize(_ output: String, into buffer: inout HTTP.Router.Response) throws(HTTP.Router.Error) {
        buffer.status = .ok
        buffer.headers.remove(Self.field)
        buffer.headers.append(HTTP.Field(name: Self.field, value: .init(unchecked: output)))
        buffer.content = nil
    }
}
