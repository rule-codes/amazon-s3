public import Amazon_S3
import HTTP_Router_Interface

extension Amazon.S3.API {
    public static func holding(_ held: Amazon.S3.Holding) -> Self {
        Self(uploads: .holding(held), objects: .holding(held), buckets: .holding(held))
    }

    public static func served(_ api: Amazon.S3.API) -> @Sendable (HTTP.Router.Request) async -> HTTP.Router.Response {
        { request in await HTTP.answer(request, with: api) }
    }
}
