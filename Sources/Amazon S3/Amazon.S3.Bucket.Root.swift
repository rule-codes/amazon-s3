public import Coder
public import HTTP
public import HTTP_Router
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

    @Coder.Builder<HTTP.Router.Request, HTTP.Router.Request>

    public var body: some HTTP.Router.`Protocol`<Void> {
        HTTP.Segment.End()
    }
}
