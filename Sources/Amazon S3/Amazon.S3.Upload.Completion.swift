import Byte
public import Coder
public import HTTP
public import HTTP_Router
public import IETF_RFC_9110

extension Amazon.S3.Upload {
    @frozen public struct Completion: Sendable, Hashable {
        public init() {}
    }
}

extension Amazon.S3.Upload.Completion: Coding {
    public typealias Input = HTTP.Router.Request

    public typealias Output = [String]

    public typealias Buffer = HTTP.Router.Request

    public typealias Failure = HTTP.Router.Error

    public typealias Body = Never

    public func parse(_ input: inout HTTP.Router.Request) throws(HTTP.Router.Error) -> [String] {
        var text = Substring(String(decoding: (input.content ?? []).map(\.bitPattern), as: UTF8.self))
        guard text.hasPrefix("<CompleteMultipartUpload>") else { throw .mismatch }
        var tags: [String] = []
        while let start = text.firstRange(of: "<ETag>"), let end = text[start.upperBound...].firstRange(of: "</ETag>") {
            tags.append(Amazon.S3.Failure.Refusal.unescaped(String(text[start.upperBound..<end.lowerBound])))
            text = text[end.upperBound...]
        }
        input.content = nil
        return tags
    }

    public func serialize(_ output: [String], into buffer: inout HTTP.Router.Request) throws(HTTP.Router.Error) {
        buffer.content = Amazon.S3.Upload.completion(of: output).utf8.map(Byte.init(bitPattern:))
    }
}
