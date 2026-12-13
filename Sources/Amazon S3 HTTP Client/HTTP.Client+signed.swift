#if HTTPClient
    public import Amazon_Signature
    import Byte
    public import HTTP
    public import HTTP_Client
    import IETF_RFC_3986
    import IETF_RFC_9110

    extension HTTP.Client {
        public func signed(
            by credential: Amazon.Signature.Credential,
            region: String,
            service: String,
            now: @escaping @Sendable () -> Int
        ) -> Self {
            prepared { request throws(HTTP.Client.Error) in
                guard case .resource(let uri) = request.target, let base = uri.base, let scheme = uri.scheme else { throw .malformed }
                let authority = String(base.value.dropFirst(scheme.value.count + 3))
                let path = Self.canonical(path: uri.path?.segments ?? [])
                let query: [Amazon.Signature.Pair] = (uri.query?.description ?? "").split(separator: "&").map { pair in
                    let parts = pair.split(separator: "=", maxSplits: 1, omittingEmptySubsequences: false)
                    return Amazon.Signature.Pair(Self.decoded(parts[0]), parts.count > 1 ? Self.decoded(parts[1]) : "")
                }
                let moment = Amazon.Signature.Moment(epoch: .seconds(now()))
                let payload = Amazon.Signature.digest((request.content ?? []).map(\.bitPattern))
                var signed = request
                for name in ["Authorization", "x-amz-content-sha256", "x-amz-date", "Host"] {
                    signed.headers.remove(IETF.RFC.`9110`.Field.Name(unchecked: name))
                }
                signed.headers.append(IETF.RFC.`9110`.Field(name: .init(unchecked: "x-amz-content-sha256"), value: .init(unchecked: payload)))
                signed.headers.append(IETF.RFC.`9110`.Field(name: .init(unchecked: "x-amz-date"), value: .init(unchecked: moment.stamp)))
                let headers = [Amazon.Signature.Pair("Host", authority)] + signed.headers.map { Amazon.Signature.Pair($0.name.description, $0.value.description) }
                let canonical = Amazon.Signature.Request(method: request.method.description, path: path, query: query, headers: headers, payload: payload)
                let authorization = Amazon.Signature.authorization(of: canonical, at: moment, region: region, service: service, credential: credential)
                signed.headers.append(IETF.RFC.`9110`.Field(name: .init(unchecked: "Authorization"), value: .init(unchecked: authorization)))
                let parameters = query.map { Amazon.Signature.escaped($0.name, slash: .escaped) + "=" + Amazon.Signature.escaped($0.value, slash: .escaped) }
                let address = base.value + Amazon.Signature.escaped(path, slash: .kept) + (parameters.isEmpty ? "" : "?" + parameters.joined(separator: "&"))
                signed.target = .resource(IETF.RFC.`3986`.URI(unchecked: address))
                return signed
            }
        }

        static func canonical(path segments: [String]) -> String {
            var path = ""
            for segment in segments {
                path += "/" + Self.decoded(segment[...])
            }
            return path.isEmpty ? "/" : path
        }

        static func decoded(_ text: Substring) -> String {
            String(decoding: IETF.RFC.`3986`.percentDecode(text.utf8), as: UTF8.self)
        }
    }
#endif
