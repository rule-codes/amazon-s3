public import Amazon_Signature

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

    public init?(key: String, reply: String) {
        let bytes = reply.utf8
        guard let start = Self.index(of: "<UploadId>", in: bytes, from: bytes.startIndex) else { return nil }
        let from = bytes.index(start, offsetBy: 10)
        guard let end = Self.index(of: "</UploadId>", in: bytes, from: from), end > from else { return nil }
        self.init(key: key, id: String(decoding: bytes[from..<end], as: UTF8.self))
    }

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

    public static func refused(_ reply: String) -> Bool {
        index(of: "<Error>", in: reply.utf8, from: reply.utf8.startIndex) != nil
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

extension Amazon.S3.Message {
    public static func start(_ key: String, in bucket: Amazon.S3.Bucket, at moment: Amazon.Signature.Moment, credential: Amazon.Signature.Credential) -> Self {
        Self("POST", in: bucket, key: key, query: [.init("uploads", "")], at: moment, credential: credential)
    }

    public static func part(
        _ number: Int,
        of upload: Amazon.S3.Upload,
        payload: String,
        in bucket: Amazon.S3.Bucket,
        at moment: Amazon.Signature.Moment,
        credential: Amazon.Signature.Credential
    ) -> Self {
        Self(
            "PUT",
            in: bucket,
            key: upload.key,
            query: [.init("partNumber", String(number)), .init("uploadId", upload.id)],
            payload: payload,
            at: moment,
            credential: credential
        )
    }

    public static func finish(
        _ upload: Amazon.S3.Upload,
        payload: String,
        in bucket: Amazon.S3.Bucket,
        at moment: Amazon.Signature.Moment,
        credential: Amazon.Signature.Credential
    ) -> Self {
        Self("POST", in: bucket, key: upload.key, query: [.init("uploadId", upload.id)], payload: payload, at: moment, credential: credential)
    }

    public static func abandon(
        _ upload: Amazon.S3.Upload,
        in bucket: Amazon.S3.Bucket,
        at moment: Amazon.Signature.Moment,
        credential: Amazon.Signature.Credential
    ) -> Self {
        Self("DELETE", in: bucket, key: upload.key, query: [.init("uploadId", upload.id)], at: moment, credential: credential)
    }
}
