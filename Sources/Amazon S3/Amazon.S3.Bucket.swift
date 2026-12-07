extension Amazon.S3 {
    /// A bucket: its name, the host of the store it is in, and the region its requests are signed for.
    public struct Bucket: Sendable, Equatable {
        public let name: String
        public let host: String
        public let region: String

        /// - Parameter region: a store that has no regions of its own takes `us-east-1`.
        public init(name: String, host: String, region: String = "us-east-1") {
            self.name = name
            self.host = host
            self.region = region
        }
    }
}

extension Amazon.S3.Bucket {
    /// The bucket's own host: its name before the store's host.
    public var authority: String {
        name + "." + host
    }

    /// The bucket's address, without a path.
    public var address: String {
        "https://" + authority
    }
}
