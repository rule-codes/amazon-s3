public import Amazon_S3
public import HTTP
public import HTTP_Router
public import HTTP_Router_Interface
public import Interface

extension Amazon.S3.API {
    @frozen
    public enum Laws {}
}

extension Amazon.S3.API.Laws {
    public static func reads(_ call: Amazon.S3.API.Call) throws(HTTP.Router.Error) -> Bool {
        try HTTP.Law.reads(call, with: Amazon.S3.API.router)
    }

    public static func answers<Head: HTTP.Answered>(
        _ operation: Head.Type,
        _ input: Head.Input,
        at path: Interface.Path<Amazon.S3.API, Head.Owner>,
        as implementation: Amazon.S3.API
    ) async -> Bool
    where Head.Input: Copyable, Head.Output: Equatable & Copyable, Head.Failure: Equatable {
        await HTTP.Law.answers(operation, input, at: path, as: implementation)
    }
}
