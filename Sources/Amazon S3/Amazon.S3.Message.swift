public import Amazon_Signature

extension Amazon.S3 {
    /// One signed request to a bucket: its method, its whole address and its headers. A body goes with it as
    /// it is; the request is signed over the body's digest.
    public struct Message: Sendable, Equatable {
        public let method: String
        public let address: String
        public let headers: [Amazon.Signature.Pair]

        /// A request with `method` for the object at `key`, or for the bucket itself without a key, signed at
        /// `moment`. `headers` are signed with it, and so is `payload`: the SHA-256 of the body in hexadecimal.
        public init(
            _ method: String,
            in bucket: Bucket,
            key: String? = nil,
            query: [Amazon.Signature.Pair] = [],
            headers: [Amazon.Signature.Pair] = [],
            payload: String = Amazon.Signature.empty,
            at moment: Amazon.Signature.Moment,
            credential: Amazon.Signature.Credential
        ) {
            let path = "/" + (key ?? "")
            var signed = headers
            signed.append(.init("Host", bucket.authority))
            signed.append(.init("x-amz-content-sha256", payload))
            signed.append(.init("x-amz-date", moment.stamp))
            let request = Amazon.Signature.Request(method: method, path: path, query: query, headers: signed, payload: payload)
            let authorization = Amazon.Signature.authorization(
                of: request,
                at: moment,
                region: bucket.region,
                service: Amazon.S3.service,
                credential: credential
            )
            let parameters: [String] = query.map {
                Amazon.Signature.escaped($0.name, slash: false) + "=" + Amazon.Signature.escaped($0.value, slash: false)
            }
            self.method = method
            self.address =
                bucket.address + Amazon.Signature.escaped(path, slash: true) + (parameters.isEmpty ? "" : "?" + parameters.joined(separator: "&"))
            self.headers = signed.filter { $0.name != "Host" } + [.init("Authorization", authorization)]
        }
    }
}

extension Amazon.S3.Message {
    /// Asks for the headers of the object at `key`: its size is its `Content-Length`.
    public static func size(
        of key: String,
        in bucket: Amazon.S3.Bucket,
        at moment: Amazon.Signature.Moment,
        credential: Amazon.Signature.Credential
    ) -> Self {
        Self("HEAD", in: bucket, key: key, at: moment, credential: credential)
    }

    /// Asks for `count` bytes of the object at `key`, from the byte at `offset`.
    public static func read(
        _ key: String,
        from offset: Int,
        count: Int,
        in bucket: Amazon.S3.Bucket,
        at moment: Amazon.Signature.Moment,
        credential: Amazon.Signature.Credential
    ) -> Self {
        Self("GET", in: bucket, key: key, headers: [.init("Range", "bytes=\(offset)-\(offset + count - 1)")], at: moment, credential: credential)
    }

    /// Asks for the whole object at `key`.
    public static func read(_ key: String, in bucket: Amazon.S3.Bucket, at moment: Amazon.Signature.Moment, credential: Amazon.Signature.Credential) -> Self {
        Self("GET", in: bucket, key: key, at: moment, credential: credential)
    }

    /// Puts a body under `key`, in place of what is there; `payload` is the SHA-256 of the body in hexadecimal.
    public static func write(
        to key: String,
        payload: String,
        in bucket: Amazon.S3.Bucket,
        at moment: Amazon.Signature.Moment,
        credential: Amazon.Signature.Credential
    ) -> Self {
        Self("PUT", in: bucket, key: key, payload: payload, at: moment, credential: credential)
    }

    /// Removes the object at `key`.
    public static func removal(
        of key: String,
        in bucket: Amazon.S3.Bucket,
        at moment: Amazon.Signature.Moment,
        credential: Amazon.Signature.Credential
    ) -> Self {
        Self("DELETE", in: bucket, key: key, at: moment, credential: credential)
    }

    /// Makes the bucket.
    public static func creation(of bucket: Amazon.S3.Bucket, at moment: Amazon.Signature.Moment, credential: Amazon.Signature.Credential) -> Self {
        Self("PUT", in: bucket, at: moment, credential: credential)
    }
}
