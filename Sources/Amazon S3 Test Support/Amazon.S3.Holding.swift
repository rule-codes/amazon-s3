public import Amazon_S3
import Synchronization

extension Amazon.S3 {
    public final class Holding: Sendable {
        let state: Mutex<State>

        public init(objects: [Amazon.S3.Key: [Byte]] = [:]) {
            state = Mutex(State(objects: objects))
        }
    }
}

extension Amazon.S3.Holding {
    public var objects: [Amazon.S3.Key: [Byte]] {
        state.withLock { $0.objects }
    }

    static var absent: Amazon.S3.Failure {
        .refused(Amazon.S3.Error(code: "NoSuchKey", message: "The specified key does not exist."), .notFound)
    }

    static var unknown: Amazon.S3.Failure {
        .refused(Amazon.S3.Error(code: "NoSuchUpload", message: "The specified upload does not exist."), .notFound)
    }
}
