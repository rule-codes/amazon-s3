extension Amazon.S3 {
    @frozen public struct Error: Sendable, Hashable {
        public let code: String
        public let message: String

        public init(code: String, message: String) {
            self.code = code
            self.message = message
        }
    }
}
