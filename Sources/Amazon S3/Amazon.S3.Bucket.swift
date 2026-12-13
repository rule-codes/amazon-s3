public import IETF_RFC_1123

extension Amazon.S3 {
    public struct Bucket: Sendable, Equatable {
        public let name: String
        public let host: IETF.RFC.`1123`.Domain
        public let region: String

        public init(name: String, host: IETF.RFC.`1123`.Domain, region: String = "us-east-1") {
            self.name = name
            self.host = host
            self.region = region
        }
    }
}

extension Amazon.S3.Bucket {
    public var authority: String {
        name + "." + host.description
    }

    public var address: String {
        "https://" + authority
    }
}
