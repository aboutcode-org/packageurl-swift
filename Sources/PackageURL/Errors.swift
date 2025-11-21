enum PurlError: Error {
    case invalidType(String)
    case invalidScheme(String)
}