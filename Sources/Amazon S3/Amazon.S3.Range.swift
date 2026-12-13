public import Cardinal
public import IETF_RFC_9110
public import Ordinal

extension Amazon.S3 {
    @frozen public struct Range: Sendable, Hashable {
        public let offset: Ordinal
        public let count: Cardinal

        public init(offset: Ordinal, count: Cardinal) {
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
        guard bounds.count == 2, let first = UInt(bounds[0]), let last = UInt(bounds[1]), last >= first else { return nil }
        self.init(offset: Ordinal(first), count: Cardinal(last - first + 1))
    }

    public var description: String {
        "bytes=\(offset)-\(UInt(Cardinal(offset) + count) - 1)"
    }
}
