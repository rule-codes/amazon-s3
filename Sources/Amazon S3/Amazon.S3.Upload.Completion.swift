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
        let text = String(decoding: (input.content ?? []).map(\.bitPattern), as: UTF8.self)
        guard text.hasPrefix("<CompleteMultipartUpload>") else { throw .mismatch }
        let tags: [String] = text.ranges(of: "<ETag>").compactMap { start in
            guard let end = text[start.upperBound...].firstRange(of: "</ETag>") else { return nil }
            return Amazon.S3.Failure.Refusal.unescaped(String(text[start.upperBound..<end.lowerBound]))
        }
        input.content = nil
        return tags
    }

    public func serialize(_ output: [String], into buffer: inout HTTP.Router.Request) throws(HTTP.Router.Error) {
        buffer.content = Amazon.S3.Upload.completion(of: output).utf8.map(Byte.init(bitPattern:))
    }
}
