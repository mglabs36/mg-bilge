extension KeyedDecodingContainer {
    /// Eski kayıtlarda bulunmayan alanlar için varsayılan değer; güncelleme sonrası ilerleme kaybolmasın.
    func value<T: Decodable>(_ key: Key, or fallback: T) -> T { (try? decodeIfPresent(T.self, forKey: key)) ?? fallback }
}
