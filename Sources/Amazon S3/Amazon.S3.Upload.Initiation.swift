import Byte
public import Coder
public import HTTP
public import HTTP_Router
public import IETF_RFC_9110

extension Amazon.S3.Upload {
    @frozen public struct Initiation: Sendable {
        public init() {}
    }
}

extension Amazon.S3.Upload.Initiation: Coding {
    public typealias Input = HTTP.Router.Response

    public typealias Output = Amazon.S3.Upload

    public typealias Buffer = HTTP.Router.Response

    public typealias Failure = HTTP.Router.Error

    public typealias Body = Never

    public func parse(_ input: inout HTTP.Router.Response) throws(HTTP.Router.Error) -> Amazon.S3.Upload {
        guard input.status.isSuccessful else { throw .mismatch }
        let text = String(decoding: (input.content ?? []).map(\.bitPattern), as: UTF8.self)
        guard
            let key = Amazon.S3.Failure.Refusal.element("Key", in: text),
            let id = Amazon.S3.Failure.Refusal.element("UploadId", in: text),
            !id.isEmpty
        else { throw .malformed }
        input.content = nil
        return Amazon.S3.Upload(key: key, id: id)
    }

    public func serialize(_ output: Amazon.S3.Upload, into buffer: inout HTTP.Router.Response) throws(HTTP.Router.Error) {
        let text =
            "<InitiateMultipartUploadResult><Key>" + Amazon.S3.Upload.escaped(output.key) + "</Key><UploadId>"
            + Amazon.S3.Upload.escaped(output.id) + "</UploadId></InitiateMultipartUploadResult>"
        buffer.status = .ok
        buffer.headers.remove(.contentType)
        buffer.headers.append(HTTP.Field(name: .contentType, value: .init(unchecked: "application/xml")))
        buffer.content = text.utf8.map(Byte.init(bitPattern:))
    }
}
