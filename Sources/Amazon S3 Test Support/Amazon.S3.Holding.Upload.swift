import Amazon_S3
import Synchronization

extension Amazon.S3.Holding {

    struct Upload {
        let key: Amazon.S3.Key
        var parts: [String: [Byte]] = [:]
    }
}
