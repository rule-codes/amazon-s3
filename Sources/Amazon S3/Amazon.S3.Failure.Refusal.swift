import Byte
public import Coder
public import HTTP
public import HTTP_Router
public import IETF_RFC_9110

extension Amazon.S3.Failure {
    @frozen public struct Refusal: Sendable {
        public let withinSuccess: Bool

        public init(withinSuccess: Bool = false) {
            self.withinSuccess = withinSuccess
        }
    }
}

extension Amazon.S3.Failure.Refusal: Coding {
    public typealias Input = HTTP.Router.Response

    public typealias Output = Amazon.S3.Failure

    public typealias Buffer = HTTP.Router.Response

    public typealias Failure = HTTP.Router.Error

    public typealias Body = Never

    public func parse(_ input: inout HTTP.Router.Response) throws(HTTP.Router.Error) -> Amazon.S3.Failure {
        let text = String(decoding: (input.content ?? []).map(\.bitPattern), as: UTF8.self)
        let failed = input.status.isClientError || input.status.isServerError
        guard failed || (withinSuccess && input.status.isSuccessful && Self.element("Code", in: text) != nil) else { throw .mismatch }
        let error = Self.element("Code", in: text).map { Amazon.S3.Error(code: $0, message: Self.element("Message", in: text) ?? "") }
        input.content = nil
        return .refused(error, input.status)
    }

    public func serialize(_ output: Amazon.S3.Failure, into buffer: inout HTTP.Router.Response) throws(HTTP.Router.Error) {
        guard case .refused(let error, let status) = output else { throw .unprintable }
        buffer.status = status
        buffer.headers.remove(.contentType)
        guard let error else {
            buffer.content = nil
            return
        }
        let text = "<Error><Code>" + Amazon.S3.Upload.escaped(error.code) + "</Code><Message>" + Amazon.S3.Upload.escaped(error.message) + "</Message></Error>"
        buffer.headers.append(HTTP.Field(name: .contentType, value: .init(unchecked: "application/xml")))
        buffer.content = text.utf8.map(Byte.init(bitPattern:))
    }

    static func element(_ name: String, in text: String) -> String? {
        let bytes = text.utf8
        guard let start = Amazon.S3.Upload.index(of: "<" + name + ">", in: bytes, from: bytes.startIndex) else { return nil }
        let from = bytes.index(start, offsetBy: name.utf8.count + 2)
        guard let end = Amazon.S3.Upload.index(of: "</" + name + ">", in: bytes, from: from) else { return nil }
        return Self.unescaped(String(decoding: bytes[from..<end], as: UTF8.self))
    }

    static func unescaped(_ text: String) -> String {
        text.replacing("&lt;", with: "<").replacing("&gt;", with: ">").replacing("&quot;", with: "\"").replacing("&apos;", with: "'").replacing("&amp;", with: "&")
    }
}
