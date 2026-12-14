import Errors

extension URIError: ErrorNamespaced, ErrorDispositionProviding {
    public static let errorNamespace = "uri"

    public var errorCode: String {
        switch self {
        case .missingScheme: return "missing_scheme"
        case .invalidScheme: return "invalid_scheme"
        case .invalidUserInfo: return "invalid_user_info"
        case .invalidHost: return "invalid_host"
        case .invalidPort: return "invalid_port"
        case .invalidPath: return "invalid_path"
        case .invalidSegment: return "invalid_segment"
        case .invalidQuery: return "invalid_query"
        case .invalidFragment: return "invalid_fragment"
        case .pathMustBeAbsoluteWithAuthority: return "path_must_be_absolute_with_authority"
        case .pathStartsWithDoubleSlash: return "path_starts_with_double_slash"
        case .colonInFirstSegment: return "colon_in_first_segment"
        case .unexpectedScheme: return "unexpected_scheme"
        case .missingHost: return "missing_host"
        case .unexpectedComponent: return "unexpected_component"
        case .foundationRejected: return "foundation_rejected"
        }
    }

    public var errorDisposition: ErrorDisposition? {
        switch self {
        case .foundationRejected:
            return .permanent

        default:
            return .invalid_input
        }
    }
}
