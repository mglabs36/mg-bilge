import BilgeCore
import Foundation
import Security

/// İlerlemenin uygulama klasörü dışındaki kopyası.
protocol ProgressVault {
    func load() -> PlayerProgress?
    func save(_ progress: PlayerProgress)
    func clear()
}

/// Anahtarlık, uygulama silinip yeniden kurulsa da genellikle korunur. Yazılamazsa oyun etkilenmez; asıl kayıt dosyadadır.
struct KeychainVault: ProgressVault {
    private let query: [CFString: Any] = [kSecClass: kSecClassGenericPassword, kSecAttrService: "com.mglabs.bilge.yedek", kSecAttrAccount: "ilerleme"]

    func load() -> PlayerProgress? {
        var item: CFTypeRef?
        let request = query.merging([kSecReturnData: true, kSecMatchLimit: kSecMatchLimitOne]) { $1 }
        guard SecItemCopyMatching(request as CFDictionary, &item) == errSecSuccess, let packed = item as? NSData,
              let data = try? packed.decompressed(using: .zlib) as Data else { return nil }
        return try? ProgressBackup.decode(data)
    }

    func save(_ progress: PlayerProgress) {
        guard let data = try? ProgressBackup.encode(progress), let packed = try? (data as NSData).compressed(using: .zlib) as Data else { return }
        let value: [CFString: Any] = [kSecValueData: packed, kSecAttrAccessible: kSecAttrAccessibleAfterFirstUnlock]
        if SecItemUpdate(query as CFDictionary, value as CFDictionary) == errSecItemNotFound {
            SecItemAdd(query.merging(value) { $1 } as CFDictionary, nil)
        }
    }

    func clear() { SecItemDelete(query as CFDictionary) }
}
