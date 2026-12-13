import Amazon_S3

extension Amazon.S3.Holding {

    struct Upload {
        let key: Amazon.S3.Key
        var parts: [String: [Byte]] = [:]
    }
}
