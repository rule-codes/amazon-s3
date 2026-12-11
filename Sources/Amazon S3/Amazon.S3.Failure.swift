public import IETF_RFC_9110

extension Amazon.S3 {
    @frozen public enum Failure: Swift.Error, Hashable, Sendable {
        case refused(Amazon.S3.Error?, IETF.RFC.`9110`.Status)
        case unreachable
        case unreadable
    }
}
