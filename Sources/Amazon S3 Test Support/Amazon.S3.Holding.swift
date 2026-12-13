public import Amazon_S3

extension Amazon.S3 {
    public actor Holding {
        public private(set) var objects: [Amazon.S3.Key: [Byte]]
        private(set) var buckets: Int = 0
        private var uploads: [String: Upload] = [:]
        private var started: Int = 0

        public init(objects: [Amazon.S3.Key: [Byte]] = [:]) {
            self.objects = objects
        }
    }
}

extension Amazon.S3.Holding {
    static var absent: Amazon.S3.Failure {
        .refused(Amazon.S3.Error(code: "NoSuchKey", message: "The specified key does not exist."), .notFound)
    }

    static var unknown: Amazon.S3.Failure {
        .refused(Amazon.S3.Error(code: "NoSuchUpload", message: "The specified upload does not exist."), .notFound)
    }
}

extension Amazon.S3.Holding {
    func write(_ bytes: [Byte], to key: Amazon.S3.Key) {
        objects[key] = bytes
    }

    func slice(_ key: Amazon.S3.Key, range: Amazon.S3.Range) throws(Amazon.S3.Failure) -> [Byte] {
        guard let bytes = objects[key] else { throw Self.absent }
        let offset = Int(clamping: Cardinal(range.offset))
        guard offset < bytes.count else {
            throw .refused(Amazon.S3.Error(code: "InvalidRange", message: "The requested range is not satisfiable"), .rangeNotSatisfiable)
        }
        return Array(bytes[offset..<min(bytes.count, offset + Int(clamping: range.count))])
    }

    func read(_ key: Amazon.S3.Key) throws(Amazon.S3.Failure) -> [Byte] {
        guard let bytes = objects[key] else { throw Self.absent }
        return bytes
    }

    func size(of key: Amazon.S3.Key) throws(Amazon.S3.Failure) -> Cardinal {
        guard let bytes = objects[key] else { throw .refused(nil, .notFound) }
        return Cardinal(UInt(bytes.count))
    }

    func remove(_ key: Amazon.S3.Key) {
        objects[key] = nil
    }

    func create() {
        buckets += 1
    }
}

extension Amazon.S3.Holding {
    func start(_ key: Amazon.S3.Key) -> Amazon.S3.Upload {
        started += 1
        let id = "upload-\(started)"
        uploads[id] = Upload(key: key)
        return Amazon.S3.Upload(key: key.description, id: id)
    }

    func send(_ bytes: [Byte], to upload: Amazon.S3.Upload, part number: Int) throws(Amazon.S3.Failure) -> String {
        guard uploads[upload.id]?.key.description == upload.key else { throw Self.unknown }
        let tag = "\"\(upload.id)-\(number)\""
        uploads[upload.id]?.parts[tag] = bytes
        return tag
    }

    func finish(_ upload: Amazon.S3.Upload, tags: [String]) throws(Amazon.S3.Failure) {
        guard let held = uploads[upload.id], held.key.description == upload.key else { throw Self.unknown }
        var bytes: [Byte] = []
        for tag in tags {
            guard let part = held.parts[tag] else {
                throw .refused(Amazon.S3.Error(code: "InvalidPart", message: "One or more of the specified parts could not be found."), .badRequest)
            }
            bytes += part
        }
        objects[held.key] = bytes
        uploads[upload.id] = nil
    }

    func abandon(_ upload: Amazon.S3.Upload) throws(Amazon.S3.Failure) {
        guard uploads.removeValue(forKey: upload.id) != nil else { throw Self.unknown }
    }
}
