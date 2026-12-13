public import Amazon_Signature

extension Amazon.S3 {
    @frozen
    public struct Link: Sendable, Equatable {
        public let address: String

        public init(
            to key: String,
            in bucket: Bucket,
            lasting duration: Duration,
            at moment: Amazon.Signature.Moment,
            credential: Amazon.Signature.Credential
        ) {
            let scope = Amazon.Signature.Scope(moment: moment, region: bucket.region, service: Amazon.S3.service)
            let path = "/" + key
            let query: [Amazon.Signature.Pair] = [
                .init("X-Amz-Algorithm", Amazon.Signature.algorithm),
                .init("X-Amz-Credential", credential.id + "/" + scope.path),
                .init("X-Amz-Date", moment.stamp),
                .init("X-Amz-Expires", String(duration.components.seconds)),
                .init("X-Amz-SignedHeaders", "host"),
            ]
            let request = Amazon.Signature.Request(
                method: "GET",
                path: path,
                query: query,
                headers: [.init("Host", bucket.authority)],
                payload: Self.unsigned
            )
            let signature = Amazon.Signature.code(of: request, at: moment, region: bucket.region, service: Amazon.S3.service, credential: credential)
            let parameters: [String] = (query + [.init("X-Amz-Signature", signature)]).map {
                Amazon.Signature.escaped($0.name, slash: .escaped) + "=" + Amazon.Signature.escaped($0.value, slash: .escaped)
            }
            address = bucket.address + Amazon.Signature.escaped(path, slash: .kept) + "?" + parameters.joined(separator: "&")
        }
    }
}

extension Amazon.S3.Link {
    static let unsigned = "UNSIGNED-PAYLOAD"
}
