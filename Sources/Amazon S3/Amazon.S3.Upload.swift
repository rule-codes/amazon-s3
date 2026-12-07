public import Amazon_Signature

extension Amazon.S3 {
    @frozen
    public struct Upload: Sendable, Equatable {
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
        let bytes = Array(reply.utf8)
        guard let start = Self.index(of: "<UploadId>", in: bytes, from: 0) else { return nil }
        let from = start + 10
        guard let end = Self.index(of: "</UploadId>", in: bytes, from: from), end > from else { return nil }
        self.init(key: key, id: String(decoding: bytes[from..<end], as: UTF8.self))
    }

    public static func completion(of tags: [String]) -> String {
        var text = "<CompleteMultipartUpload>"
        for (index, tag) in tags.enumerated() {
            text += "<Part><PartNumber>\(index + 1)</PartNumber><ETag>\(escaped(tag))</ETag></Part>"
        }
        return text + "</CompleteMultipartUpload>"
    }

    public static func refused(_ reply: String) -> Bool {
        index(of: "<Error>", in: Array(reply.utf8), from: 0) != nil
    }

    static func index(of mark: String, in bytes: [UInt8], from start: Int) -> Int? {
        let mark = Array(mark.utf8)
        guard !mark.isEmpty, bytes.count >= mark.count, start <= bytes.count - mark.count else { return nil }
        for index in start...(bytes.count - mark.count) where bytes[index] == mark[0] {
            if Array(bytes[index..<index + mark.count]) == mark { return index }
        }
        return nil
    }

    static func escaped(_ text: String) -> String {
        var result = ""
        for character in text {
            switch character {
            case "&": result += "&amp;"
            case "<": result += "&lt;"
            case ">": result += "&gt;"
            case "\"": result += "&quot;"
            default: result.append(character)
            }
        }
        return result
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
