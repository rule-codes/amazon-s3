import Amazon_S3
import Synchronization

extension Amazon.S3.Holding {
    struct State {
        var objects: [Amazon.S3.Key: [Byte]]
        var buckets: Int = 0
        var uploads: [String: Upload] = [:]
        var started: Int = 0
    }
}
