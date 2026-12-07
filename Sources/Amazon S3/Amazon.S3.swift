public import Amazon

extension Amazon {
    /// The Simple Storage Service's protocol: objects in a bucket, each under a key. Other object stores speak it
    /// too.
    public enum S3 {}
}

extension Amazon.S3 {
    /// The name of the service, as a signature's scope states it.
    public static let service = "s3"
}
