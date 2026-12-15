public import Amazon_S3

extension Amazon.S3.Objects {
    public static func holding(_ held: Amazon.S3.Holding) -> Self {
        Self(
            write: { input throws(Amazon.S3.Failure) in await held.write(input.bytes, to: input.key) },
            slice: { input throws(Amazon.S3.Failure) in try await held.slice(input.key, range: input.range) },
            size: { input throws(Amazon.S3.Failure) in try await held.size(of: input.key) },
            read: { input throws(Amazon.S3.Failure) in try await held.read(input.key) },
            remove: { input throws(Amazon.S3.Failure) in await held.remove(input.key) }
        )
    }
}

extension Amazon.S3.Buckets {
    public static func holding(_ held: Amazon.S3.Holding) -> Self {
        Self(create: { _ throws(Amazon.S3.Failure) in await held.create() })
    }
}

extension Amazon.S3.Uploads {
    public static func holding(_ held: Amazon.S3.Holding) -> Self {
        Self(
            start: { input throws(Amazon.S3.Failure) in await held.start(input.key) },
            send: { input throws(Amazon.S3.Failure) in try await held.send(input.bytes, to: input.upload, part: input.number) },
            finish: { input throws(Amazon.S3.Failure) in try await held.finish(input.upload, tags: input.tags) },
            abandon: { input throws(Amazon.S3.Failure) in try await held.abandon(input.upload) }
        )
    }
}
