extension Amazon.S3 {
    @frozen public struct Key: RawRepresentable, Sendable, Hashable {
        public let rawValue: String

        public init(rawValue: String) {
            self.rawValue = rawValue
        }
    }
}

extension Amazon.S3.Key: ExpressibleByStringLiteral {
    public init(stringLiteral value: String) {
        self.init(rawValue: value)
    }
}

extension Amazon.S3.Key: LosslessStringConvertible {
    public init?(_ description: String) {
        guard !description.isEmpty else { return nil }
        self.init(rawValue: description)
    }

    public var description: String { rawValue }
}
