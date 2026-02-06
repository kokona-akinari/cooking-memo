//
//  Recipe.swift
//  CookingMemo
//
//  レシピデータモデル - 計画書のデータモデルに準拠
//

import Foundation
import FirebaseFirestore

/// レシピを表すデータモデル
/// Firestoreとの連携を想定したCodable準拠
struct Recipe: Identifiable, Codable {
    /// FirestoreドキュメントID
    @DocumentID var id: String?

    /// ユーザーID（所有者）
    var userId: String

    /// レシピのタイトル
    var title: String

    /// 元のURL（レシピサイトのURL）
    var sourceUrl: String

    /// サムネイル画像URL
    var thumbnailUrl: String?

    /// メモ・コメント
    var memo: String?

    /// タグ（カテゴリ分類用）
    var tags: [String]

    /// お気に入りフラグ
    var isFavorite: Bool

    /// 作成日時
    @ServerTimestamp var createdAt: Timestamp?

    /// 更新日時
    @ServerTimestamp var updatedAt: Timestamp?

    /// CodingKeys - Firestoreのフィールド名とマッピング
    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case title
        case sourceUrl = "source_url"
        case thumbnailUrl = "thumbnail_url"
        case memo
        case tags
        case isFavorite = "is_favorite"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }

    /// 初期化（新規レシピ作成用）
    init(
        id: String? = nil,
        userId: String,
        title: String,
        sourceUrl: String,
        thumbnailUrl: String? = nil,
        memo: String? = nil,
        tags: [String] = [],
        isFavorite: Bool = false
    ) {
        self.id = id
        self.userId = userId
        self.title = title
        self.sourceUrl = sourceUrl
        self.thumbnailUrl = thumbnailUrl
        self.memo = memo
        self.tags = tags
        self.isFavorite = isFavorite
    }
}

// MARK: - サンプルデータ（プレビュー用）
extension Recipe {
    static let sampleRecipes: [Recipe] = [
        Recipe(
            id: "1",
            userId: "user123",
            title: "簡単カレーライス",
            sourceUrl: "https://example.com/curry",
            thumbnailUrl: nil,
            memo: "玉ねぎを多めに入れると美味しい",
            tags: ["カレー", "定番"],
            isFavorite: true
        ),
        Recipe(
            id: "2",
            userId: "user123",
            title: "肉じゃが",
            sourceUrl: "https://example.com/nikujaga",
            thumbnailUrl: nil,
            memo: nil,
            tags: ["和食", "煮物"],
            isFavorite: false
        )
    ]
}
