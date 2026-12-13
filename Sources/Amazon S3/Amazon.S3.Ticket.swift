public import Amazon_Signature
import Byte
public import Cardinal
import IETF_RFC_4648

extension Amazon.S3 {
    public struct Ticket: Sendable, Equatable {
        public let address: String
        public let fields: [Amazon.Signature.Pair]

        public init(
            for key: String,
            size: Cardinal,
            in bucket: Bucket,
            redirect: String,
            expiry: Amazon.Signature.Moment,
            at moment: Amazon.Signature.Moment,
            credential: Amazon.Signature.Credential
        ) {
            let scope = Amazon.Signature.Scope(moment: moment, region: bucket.region, service: Amazon.S3.service)
            let holder = credential.id + "/" + scope.path
            let quoted = Self.quoted
            let conditions: [String] = [
                "{\"bucket\":" + quoted(bucket.name) + "}",
                "{\"key\":" + quoted(key) + "}",
                "{\"success_action_redirect\":" + quoted(redirect) + "}",
                "[\"content-length-range\",\(size),\(size)]",
                "{\"x-amz-algorithm\":" + quoted(Amazon.Signature.algorithm) + "}",
                "{\"x-amz-credential\":" + quoted(holder) + "}",
                "{\"x-amz-date\":" + quoted(moment.stamp) + "}",
            ]
            let text = "{\"expiration\":" + quoted(expiry.extended) + ",\"conditions\":[" + conditions.joined(separator: ",") + "]}"
            let policy = IETF.RFC.`4648`.Base64.Encoder()(text.utf8.map { Byte($0) })
            address = bucket.address + "/"
            fields = [
                .init("key", key),
                .init("success_action_redirect", redirect),
                .init("x-amz-algorithm", Amazon.Signature.algorithm),
                .init("x-amz-credential", holder),
                .init("x-amz-date", moment.stamp),
                .init("policy", policy),
                .init("x-amz-signature", Amazon.Signature.code(of: policy, key: Amazon.Signature.key(of: credential, for: scope))),
            ]
        }
    }
}

extension Amazon.S3.Ticket {
    static func quoted(_ text: String) -> String {
        var result = "\""
        for scalar in text.unicodeScalars {
            switch scalar {
            case "\"": result += "\\\""

            case "\\": result += "\\\\"

            case _ where scalar.value < 0x20:
                let digits = String(scalar.value, radix: 16)
                result += "\\u" + String(repeating: "0", count: 4 - digits.count) + digits

            default: result.unicodeScalars.append(scalar)
            }
        }
        return result + "\""
    }
}
