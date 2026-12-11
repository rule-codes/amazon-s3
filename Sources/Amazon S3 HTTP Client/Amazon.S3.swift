#if HTTPClient
    public import Amazon_S3
    public import Amazon_Signature
    public import HTTP
    public import HTTP_Client
    import IETF_RFC_3986

    extension Amazon.S3 {
        public static func client(
            bucket: Amazon.S3.Bucket,
            credential: Amazon.Signature.Credential,
            now: @escaping @Sendable () -> Int,
            over client: HTTP.Client
        ) -> HTTP.Client {
            client
                .signed(by: credential, region: bucket.region, service: Amazon.S3.service, now: now)
                .origin(IETF.RFC.`3986`.URI(unchecked: bucket.address))
        }
    }
#endif
