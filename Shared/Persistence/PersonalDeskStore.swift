import Foundation

public struct CustomWatchlistDesk: Codable, Identifiable, Hashable, Sendable {
    public let id: String
    public var name: String
    public var iconName: String
    public var assets: [MacroAssetID]
    public let createdAt: Date

    public init(
        id: String = UUID().uuidString,
        name: String,
        iconName: String = "star.fill",
        assets: [MacroAssetID],
        createdAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.iconName = iconName
        self.assets = assets
        self.createdAt = createdAt
    }
}

public enum PersonalDeskStore: Sendable {
    public static let maxNoteLength: Int = 280
    public static let maxDesks: Int = 12
    public static let maxDeskNameLength: Int = 32
    private static let defaultIconName: String = "star.fill"

    private struct LossyDeskElement: Decodable {
        let value: CustomWatchlistDesk?

        init(from decoder: Decoder) {
            self.value = try? CustomWatchlistDesk(from: decoder)
        }
    }

    public static let availableIcons: [String] = [
        "star.fill",
        "bolt.fill",
        "flame.fill",
        "crown.fill",
        "chart.line.uptrend.xyaxis",
        "scope",
        "shield.fill",
        "diamond.fill",
        "globe",
        "cpu"
    ]

    public static func loadDesks(defaults: UserDefaults = .standard) -> [CustomWatchlistDesk] {
        guard let data = SnapshotStore.loadCustomDesksData(defaults: defaults) else {
            return []
        }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        if let decoded = try? decoder.decode([CustomWatchlistDesk].self, from: data) {
            return normalizeDesks(decoded)
        }
        if let lossy = try? decoder.decode([LossyDeskElement].self, from: data) {
            return normalizeDesks(lossy.compactMap(\.value))
        }
        return []
    }

    public static func saveDesks(
        _ desks: [CustomWatchlistDesk],
        defaults: UserDefaults = .standard
    ) {
        let normalized = normalizeDesks(desks)
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(normalized) else { return }
        SnapshotStore.saveCustomDesksData(data, defaults: defaults)
    }

    public static func upsertDesk(
        _ desk: CustomWatchlistDesk,
        existing: [CustomWatchlistDesk],
        defaults: UserDefaults = .standard
    ) -> [CustomWatchlistDesk] {
        guard let sanitized = sanitizeDesk(desk) else {
            return existing
        }

        var updated = existing
        if let index = updated.firstIndex(where: { $0.id == sanitized.id }) {
            updated[index] = sanitized
        } else {
            updated.append(sanitized)
        }

        let normalized = normalizeDesks(updated)
        saveDesks(normalized, defaults: defaults)
        return normalized
    }

    public static func deleteDesk(
        id: String,
        existing: [CustomWatchlistDesk],
        defaults: UserDefaults = .standard
    ) -> [CustomWatchlistDesk] {
        let updated = normalizeDesks(existing.filter { $0.id != id })
        saveDesks(updated, defaults: defaults)
        return updated
    }

    public static func loadNotes(defaults: UserDefaults = .standard) -> [String: String] {
        guard let data = SnapshotStore.loadAssetNotesData(defaults: defaults) else {
            return [:]
        }
        let decoder = JSONDecoder()
        guard let decoded = try? decoder.decode([String: String].self, from: data) else {
            return [:]
        }

        var cleaned: [String: String] = [:]
        cleaned.reserveCapacity(decoded.count)
        for (key, value) in decoded {
            let trimmedKey = key.trimmingCharacters(in: .whitespacesAndNewlines)
            guard trimmedKey.isEmpty == false else { continue }
            let trimmedValue = value.trimmingCharacters(in: .whitespacesAndNewlines)
            guard trimmedValue.isEmpty == false else { continue }
            cleaned[trimmedKey] = String(trimmedValue.prefix(maxNoteLength))
        }
        return cleaned
    }

    public static func saveNote(
        _ text: String,
        for asset: MacroAssetID,
        existing: [String: String],
        defaults: UserDefaults = .standard
    ) -> [String: String] {
        var updated = existing
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            updated.removeValue(forKey: asset.rawValue)
        } else {
            updated[asset.rawValue] = String(trimmed.prefix(maxNoteLength))
        }

        let encoder = JSONEncoder()
        if let data = try? encoder.encode(updated) {
            SnapshotStore.saveAssetNotesData(data, defaults: defaults)
        }
        return updated
    }

    // MARK: - Private Helpers

    private static func sanitizeDesk(_ desk: CustomWatchlistDesk) -> CustomWatchlistDesk? {
        let trimmedID = desk.id.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedName = String(
            desk.name
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .prefix(maxDeskNameLength)
        )
        guard trimmedID.isEmpty == false, trimmedName.isEmpty == false else {
            return nil
        }

        let trimmedIcon = desk.iconName.trimmingCharacters(in: .whitespacesAndNewlines)
        let safeIcon = trimmedIcon.isEmpty ? defaultIconName : trimmedIcon

        var seenAssets = Set<MacroAssetID>()
        let uniqueAssets = desk.assets.filter { seenAssets.insert($0).inserted }

        return CustomWatchlistDesk(
            id: trimmedID,
            name: trimmedName,
            iconName: safeIcon,
            assets: uniqueAssets,
            createdAt: desk.createdAt
        )
    }

    private static func normalizeDesks(_ desks: [CustomWatchlistDesk]) -> [CustomWatchlistDesk] {
        var result: [CustomWatchlistDesk] = []
        result.reserveCapacity(min(desks.count, maxDesks))
        var indexByID: [String: Int] = [:]

        for desk in desks {
            guard let sanitized = sanitizeDesk(desk) else { continue }
            if let existingIndex = indexByID[sanitized.id] {
                result[existingIndex] = sanitized
            } else {
                indexByID[sanitized.id] = result.count
                result.append(sanitized)
            }
        }
        if result.count > maxDesks {
            result = Array(result.suffix(maxDesks))
        }
        return result
    }
}
