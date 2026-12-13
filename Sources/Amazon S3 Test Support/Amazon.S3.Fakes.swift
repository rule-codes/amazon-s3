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
                    let offset = Int(clamping: Cardinal(input.range.offset))
                    guard offset < bytes.count else {
                        throw .refused(Amazon.S3.Error(code: "InvalidRange", message: "The requested range is not satisfiable"), .rangeNotSatisfiable)
                    }
                    return Array(bytes[offset..<min(bytes.count, offset + Int(clamping: input.range.count))])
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
                    return Cardinal(UInt(bytes.count))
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

extension Amazon.S3.Uploads {
    public static func holding(_ held: Amazon.S3.Holding) -> Self {
        Self(
            start: { input throws(Amazon.S3.Failure) in
                held.state.withLock { state in
                    state.started += 1
                    let id = "upload-\(state.started)"
                    state.uploads[id] = .init(key: input.key)
                    return Amazon.S3.Upload(key: input.key.description, id: id)
                }
            },
            send: { input throws(Amazon.S3.Failure) in
                try held.state.withLock { state throws(Amazon.S3.Failure) in
                    guard state.uploads[input.upload.id]?.key.description == input.upload.key else { throw Amazon.S3.Holding.unknown }
                    let tag = "\"\(input.upload.id)-\(input.number)\""
                    state.uploads[input.upload.id]?.parts[tag] = input.bytes
                    return tag
                }
            },
            finish: { input throws(Amazon.S3.Failure) in
                try held.state.withLock { state throws(Amazon.S3.Failure) in
                    guard let upload = state.uploads[input.upload.id], upload.key.description == input.upload.key else {
                        throw Amazon.S3.Holding.unknown
                    }
                    var bytes: [Byte] = []
                    for tag in input.tags {
                        guard let part = upload.parts[tag] else {
                            throw .refused(Amazon.S3.Error(code: "InvalidPart", message: "One or more of the specified parts could not be found."), .badRequest)
                        }
                        bytes += part
                    }
                    state.objects[upload.key] = bytes
                    state.uploads[input.upload.id] = nil
                }
            },
            abandon: { input throws(Amazon.S3.Failure) in
                try held.state.withLock { state throws(Amazon.S3.Failure) in
                    guard state.uploads.removeValue(forKey: input.upload.id) != nil else { throw Amazon.S3.Holding.unknown }
                }
            }
        )
    }
}
