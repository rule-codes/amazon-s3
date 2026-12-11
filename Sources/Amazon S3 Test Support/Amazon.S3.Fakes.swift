public import Amazon_S3
import Synchronization

extension Amazon.S3.Objects {
    public static func holding(_ held: Amazon.S3.Holding) -> Self {
        Self(
            write: { input throws(Amazon.S3.Failure) in
                held.state.withLock { state in
                    state.objects[input.key] = input.bytes
                }
            },
            slice: { input throws(Amazon.S3.Failure) in
                try held.state.withLock { state throws(Amazon.S3.Failure) in
                    guard let bytes = state.objects[input.key] else { throw Amazon.S3.Holding.absent }
                    guard input.range.offset < bytes.count else {
                        throw .refused(Amazon.S3.Error(code: "InvalidRange", message: "The requested range is not satisfiable"), .rangeNotSatisfiable)
                    }
                    return Array(bytes[input.range.offset..<min(bytes.count, input.range.offset + input.range.count)])
                }
            },
            read: { input throws(Amazon.S3.Failure) in
                try held.state.withLock { state throws(Amazon.S3.Failure) in
                    guard let bytes = state.objects[input.key] else { throw Amazon.S3.Holding.absent }
                    return bytes
                }
            },
            size: { input throws(Amazon.S3.Failure) in
                try held.state.withLock { state throws(Amazon.S3.Failure) in
                    guard let bytes = state.objects[input.key] else { throw .refused(nil, .notFound) }
                    return bytes.count
                }
            },
            remove: { input throws(Amazon.S3.Failure) in
                held.state.withLock { state in
                    state.objects[input.key] = nil
                }
            }
        )
    }
}

extension Amazon.S3.Buckets {
    public static func holding(_ held: Amazon.S3.Holding) -> Self {
        Self(create: { _ throws(Amazon.S3.Failure) in
            held.state.withLock { state in
                state.buckets += 1
            }
        })
    }
}
