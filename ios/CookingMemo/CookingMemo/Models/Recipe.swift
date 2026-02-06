//
//  Recipe.swift
//  CookingMemo
//
//  レシピデータモデル - 計画書のデータモデルに準拠
//

import Foundation
import FirebaseFirestore

/// 材料を表すデータモデル
struct Ingredient: Codable, Hashable {
    var name: String      // 材料名
    var amount: String    // 分量（例: "200g", "大さじ1"）

    init(name: String, amount: String) {
        self.name = name
        self.amount = amount
    }
}

/// 調理手順を表すデータモデル
struct CookingStep: Codable, Hashable {
    var stepNumber: Int   // 手順番号
    var description: String // 手順の説明
    var imageUrl: String? // 手順の画像URL（オプション）

    enum CodingKeys: String, CodingKey {
        case stepNumber = "step_number"
        case description
        case imageUrl = "image_url"
    }

    init(stepNumber: Int, description: String, imageUrl: String? = nil) {
        self.stepNumber = stepNumber
        self.description = description
        self.imageUrl = imageUrl
    }
}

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

    /// 調理時間（分）
    var cookingTime: Int?

    /// 何人前
    var servings: Int?

    /// 材料リスト
    var ingredients: [Ingredient]

    /// 調理手順
    var steps: [CookingStep]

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
        case cookingTime = "cooking_time"
        case servings
        case ingredients
        case steps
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
        isFavorite: Bool = false,
        cookingTime: Int? = nil,
        servings: Int? = nil,
        ingredients: [Ingredient] = [],
        steps: [CookingStep] = []
    ) {
        self.id = id
        self.userId = userId
        self.title = title
        self.sourceUrl = sourceUrl
        self.thumbnailUrl = thumbnailUrl
        self.memo = memo
        self.tags = tags
        self.isFavorite = isFavorite
        self.cookingTime = cookingTime
        self.servings = servings
        self.ingredients = ingredients
        self.steps = steps
    }
}

// MARK: - サンプルデータ（プレビュー用）
extension Recipe {
    static let sampleRecipes: [Recipe] = [
        Recipe(
            id: "1",
            userId: "user123",
            title: "本格麻婆豆腐",
            sourceUrl: "https://example.com/mapo",
            thumbnailUrl: "https://images.unsplash.com/photo-1582576163090-09d3b6f8a969?w=800",
            memo: "花椒を多めに入れると本格的な痺れる辛さに！豆板醤は好みで調整してください。",
            tags: ["中華", "辛い", "豆腐"],
            isFavorite: true,
            cookingTime: 25,
            servings: 2,
            ingredients: [
                Ingredient(name: "木綿豆腐", amount: "1丁（300g）"),
                Ingredient(name: "豚ひき肉", amount: "150g"),
                Ingredient(name: "長ネギ", amount: "1/2本"),
                Ingredient(name: "にんにく", amount: "1片"),
                Ingredient(name: "生姜", amount: "1片"),
                Ingredient(name: "豆板醤", amount: "大さじ1"),
                Ingredient(name: "甜麺醤", amount: "大さじ1"),
                Ingredient(name: "鶏がらスープ", amount: "150ml"),
                Ingredient(name: "花椒", amount: "小さじ1"),
                Ingredient(name: "ごま油", amount: "大さじ1"),
                Ingredient(name: "水溶き片栗粉", amount: "適量")
            ],
            steps: [
                CookingStep(stepNumber: 1, description: "豆腐を2cm角に切り、熱湯で2分ほど茹でて水気を切る。"),
                CookingStep(stepNumber: 2, description: "長ネギ、にんにく、生姜をみじん切りにする。"),
                CookingStep(stepNumber: 3, description: "フライパンにごま油を熱し、にんにく、生姜を炒めて香りを出す。"),
                CookingStep(stepNumber: 4, description: "豚ひき肉を加えて色が変わるまで炒める。"),
                CookingStep(stepNumber: 5, description: "豆板醤、甜麺醤を加えて炒め、香りを立たせる。"),
                CookingStep(stepNumber: 6, description: "鶏がらスープを加えて煮立たせ、豆腐を加える。"),
                CookingStep(stepNumber: 7, description: "2〜3分煮たら、水溶き片栗粉でとろみをつける。"),
                CookingStep(stepNumber: 8, description: "長ネギを散らし、花椒を振りかけて完成！")
            ]
        ),
        Recipe(
            id: "2",
            userId: "user123",
            title: "基本の肉じゃが",
            sourceUrl: "https://example.com/nikujaga",
            thumbnailUrl: "https://images.unsplash.com/photo-1547424850-47ed30efd9f0?w=800",
            memo: "じゃがいもは煮崩れしにくいメークインがおすすめ",
            tags: ["和食", "煮物", "定番"],
            isFavorite: false,
            cookingTime: 40,
            servings: 4,
            ingredients: [
                Ingredient(name: "牛薄切り肉", amount: "200g"),
                Ingredient(name: "じゃがいも", amount: "4個"),
                Ingredient(name: "玉ねぎ", amount: "1個"),
                Ingredient(name: "にんじん", amount: "1本"),
                Ingredient(name: "しらたき", amount: "1袋"),
                Ingredient(name: "だし汁", amount: "400ml"),
                Ingredient(name: "醤油", amount: "大さじ3"),
                Ingredient(name: "砂糖", amount: "大さじ2"),
                Ingredient(name: "みりん", amount: "大さじ2"),
                Ingredient(name: "サラダ油", amount: "大さじ1")
            ],
            steps: [
                CookingStep(stepNumber: 1, description: "じゃがいもは皮をむいて4等分、玉ねぎはくし切り、にんじんは乱切りにする。"),
                CookingStep(stepNumber: 2, description: "しらたきは食べやすい長さに切り、熱湯で茹でてアク抜きする。"),
                CookingStep(stepNumber: 3, description: "鍋にサラダ油を熱し、牛肉を炒める。"),
                CookingStep(stepNumber: 4, description: "野菜を加えて軽く炒め、だし汁を加える。"),
                CookingStep(stepNumber: 5, description: "煮立ったらアクを取り、砂糖、みりん、醤油を加える。"),
                CookingStep(stepNumber: 6, description: "落し蓋をして中火で20〜25分煮込む。"),
                CookingStep(stepNumber: 7, description: "じゃがいもが柔らかくなったら完成。味が染みるまで少し置くとより美味しい。")
            ]
        )
    ]
}
