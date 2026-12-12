#if (os(macOS) || os(Linux)) && !DEBUG
    import Amazon_S3
    import Benchmark
    import Testing

    extension Allocations {
        @Test
        func `A route composes its parsers into closures it keeps`() {
            Self.record("Amazon.S3.Buckets.Create.route", expected: 6) { Benchmark.consume(Amazon.S3.Buckets.Create.route) }
            Self.record("Amazon.S3.Objects.Read.route", expected: 6) { Benchmark.consume(Amazon.S3.Objects.Read.route) }
            Self.record("Amazon.S3.Objects.Remove.route", expected: 6) { Benchmark.consume(Amazon.S3.Objects.Remove.route) }
            Self.record("Amazon.S3.Objects.Size.route", expected: 6) { Benchmark.consume(Amazon.S3.Objects.Size.route) }
            Self.record("Amazon.S3.Objects.Slice.route", expected: 8) { Benchmark.consume(Amazon.S3.Objects.Slice.route) }
            Self.record("Amazon.S3.Objects.Write.route", expected: 8) { Benchmark.consume(Amazon.S3.Objects.Write.route) }
            Self.record("Amazon.S3.Uploads.Abandon.route", expected: 6) { Benchmark.consume(Amazon.S3.Uploads.Abandon.route) }
            Self.record("Amazon.S3.Uploads.Finish.route", expected: 8) { Benchmark.consume(Amazon.S3.Uploads.Finish.route) }
            Self.record("Amazon.S3.Uploads.Send.route", expected: 10) { Benchmark.consume(Amazon.S3.Uploads.Send.route) }
            Self.record("Amazon.S3.Uploads.Start.route", expected: 8) { Benchmark.consume(Amazon.S3.Uploads.Start.route) }
        }
    }
#endif
