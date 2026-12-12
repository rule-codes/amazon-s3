extension Amazon.S3 {
    @frozen
    public struct Upload: Sendable, Hashable {
        public let key: String
        public let id: String

        public init(key: String, id: String) {
            self.key = key
            self.id = id
        }
    }
}

extension Amazon.S3.Upload {
    public static let least = 5_242_880

    public static func completion(of tags: [String]) -> String {
        var text = ""
        text.reserveCapacity(tags.reduce(51) { $0 + 64 + 6 * $1.utf8.count })
        text += "<CompleteMultipartUpload>"
        for (index, tag) in tags.enumerated() {
            text += "<Part><PartNumber>"
            text += String(index + 1)
            text += "</PartNumber><ETag>"
            escape(tag, into: &text)
            text += "</ETag></Part>"
        }
        text += "</CompleteMultipartUpload>"
        return text
    }

    static func index<Bytes: Swift.Collection<UInt8>>(of mark: String, in bytes: Bytes, from start: Bytes.Index) -> Bytes.Index? {
        guard !mark.isEmpty else { return nil }
        var index = start
        while index != bytes.endIndex {
            if bytes[index...].starts(with: mark.utf8) { return index }
            bytes.formIndex(after: &index)
        }
        return nil
    }

    static func escaped(_ text: String) -> String {
        var result = ""
        escape(text, into: &result)
        return result
    }

    static func escape(_ text: String, into result: inout String) {
        for character in text {
            switch character {
            case "&": result += "&amp;"
            case "<": result += "&lt;"
            case ">": result += "&gt;"
            case "\"": result += "&quot;"
            default: result.append(character)
            }
        }
    }
}
