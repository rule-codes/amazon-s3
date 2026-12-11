public import IETF_RFC_9110

extension Amazon.S3 {
    @frozen public struct Range: Sendable, Hashable {
        public let offset: Int
        public let count: Int

        public init(offset: Int, count: Int) {
            self.offset = offset
            self.count = count
        }
    }
}

extension Amazon.S3.Range {
    public static var field: IETF.RFC.`9110`.Field.Name { .init(unchecked: "Range") }
}

extension Amazon.S3.Range: LosslessStringConvertible {
    public init?(_ description: String) {
        guard description.hasPrefix("bytes=") else { return nil }
        let bounds = description.dropFirst(6).split(separator: "-", omittingEmptySubsequences: false)
        guard bounds.count == 2, let first = Int(bounds[0]), let last = Int(bounds[1]), first >= 0, last >= first else { return nil }
        self.init(offset: first, count: last - first + 1)
    }

    public var description: String {
        "bytes=\(offset)-\(offset + count - 1)"
    }
}
