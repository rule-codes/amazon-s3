public import Coder
public import HTTP
public import HTTP_Router
import IETF_RFC_3986
public import IETF_RFC_9110

extension Amazon.S3.Key {
    @frozen public struct Path: Sendable, Hashable {
        public init() {}
    }
}

extension Amazon.S3.Key.Path: Coding {
    public typealias Input = HTTP.Router.Request

    public typealias Output = Amazon.S3.Key

    public typealias Buffer = HTTP.Router.Request

    public typealias Failure = HTTP.Router.Error

    @Coder.Builder<HTTP.Router.Request, HTTP.Router.Request>

    public var body: some HTTP.Router.`Protocol`<Amazon.S3.Key> {
        HTTP.Segments.Value<String>(allowing: .unreserved).map(
            to: { segments throws(HTTP.Router.Error) -> Amazon.S3.Key in
                guard let key = Amazon.S3.Key(segments.joined(separator: "/")) else { throw .mismatch }
                return key
            },
            from: { key throws(HTTP.Router.Error) -> [String] in
                let text = key.description
                guard !text.isEmpty else { throw .unprintable }
                return text.split(separator: "/", omittingEmptySubsequences: false).map(String.init)
            }
        )
    }
}
