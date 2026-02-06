//
//  FirebaseService.swift
//  CookingMemo
//
//  Firebase連携サービス - Firestoreとの通信を担当
//

import Foundation
import FirebaseFirestore
import FirebaseAuth

/// Firebaseとの連携を行うサービスクラス
@MainActor
class FirebaseService: ObservableObject {
    // MARK: - Published Properties

    /// 取得したレシピ一覧
    @Published var recipes: [Recipe] = []

    /// 読み込み中フラグ
    @Published var isLoading = false

    /// エラーメッセージ
    @Published var errorMessage: String?

    // MARK: - Private Properties

    /// Firestoreインスタンス
    private let db = Firestore.firestore()

    /// レシピコレクションの参照
    private var recipesCollection: CollectionReference {
        db.collection("recipes")
    }

    /// 現在のユーザーID
    private var currentUserId: String? {
        Auth.auth().currentUser?.uid
    }

    // MARK: - Public Methods

    /// レシピ一覧を取得
    func fetchRecipes() async {
        guard let userId = currentUserId else {
            errorMessage = "ログインが必要です"
            return
        }

        isLoading = true
        errorMessage = nil

        do {
            // ユーザーのレシピを作成日時降順で取得
            let snapshot = try await recipesCollection
                .whereField("user_id", isEqualTo: userId)
                .order(by: "created_at", descending: true)
                .getDocuments()

            // ドキュメントをRecipeモデルに変換
            recipes = snapshot.documents.compactMap { document in
                try? document.data(as: Recipe.self)
            }
        } catch {
            errorMessage = "レシピの取得に失敗しました: \(error.localizedDescription)"
        }

        isLoading = false
    }

    /// 新しいレシピを追加
    /// - Parameter recipe: 追加するレシピ
    /// - Returns: 追加されたレシピのID
    @discardableResult
    func addRecipe(_ recipe: Recipe) async -> String? {
        guard let userId = currentUserId else {
            errorMessage = "ログインが必要です"
            return nil
        }

        do {
            // ユーザーIDを設定してレシピを作成
            var newRecipe = recipe
            newRecipe.userId = userId

            // Firestoreに追加
            let documentRef = try recipesCollection.addDocument(from: newRecipe)

            // ローカルのリストを更新
            await fetchRecipes()

            return documentRef.documentID
        } catch {
            errorMessage = "レシピの追加に失敗しました: \(error.localizedDescription)"
            return nil
        }
    }

    /// レシピを更新
    /// - Parameter recipe: 更新するレシピ
    func updateRecipe(_ recipe: Recipe) async {
        guard let recipeId = recipe.id else {
            errorMessage = "レシピIDが不正です"
            return
        }

        do {
            // Firestoreのドキュメントを更新
            try recipesCollection.document(recipeId).setData(from: recipe, merge: true)

            // ローカルのリストを更新
            if let index = recipes.firstIndex(where: { $0.id == recipeId }) {
                recipes[index] = recipe
            }
        } catch {
            errorMessage = "レシピの更新に失敗しました: \(error.localizedDescription)"
        }
    }

    /// レシピを削除
    /// - Parameter recipe: 削除するレシピ
    func deleteRecipe(_ recipe: Recipe) async {
        guard let recipeId = recipe.id else {
            errorMessage = "レシピIDが不正です"
            return
        }

        do {
            // Firestoreからドキュメントを削除
            try await recipesCollection.document(recipeId).delete()

            // ローカルのリストから削除
            recipes.removeAll { $0.id == recipeId }
        } catch {
            errorMessage = "レシピの削除に失敗しました: \(error.localizedDescription)"
        }
    }

    /// お気に入り状態を切り替え
    /// - Parameter recipe: 対象のレシピ
    func toggleFavorite(_ recipe: Recipe) async {
        var updatedRecipe = recipe
        updatedRecipe.isFavorite.toggle()
        await updateRecipe(updatedRecipe)
    }

    /// タグでレシピを検索
    /// - Parameter tag: 検索するタグ
    /// - Returns: 該当するレシピの配列
    func searchByTag(_ tag: String) async -> [Recipe] {
        guard let userId = currentUserId else {
            return []
        }

        do {
            let snapshot = try await recipesCollection
                .whereField("user_id", isEqualTo: userId)
                .whereField("tags", arrayContains: tag)
                .getDocuments()

            return snapshot.documents.compactMap { document in
                try? document.data(as: Recipe.self)
            }
        } catch {
            errorMessage = "検索に失敗しました: \(error.localizedDescription)"
            return []
        }
    }

    /// お気に入りレシピのみを取得
    /// - Returns: お気に入りレシピの配列
    func fetchFavorites() async -> [Recipe] {
        guard let userId = currentUserId else {
            return []
        }

        do {
            let snapshot = try await recipesCollection
                .whereField("user_id", isEqualTo: userId)
                .whereField("is_favorite", isEqualTo: true)
                .order(by: "created_at", descending: true)
                .getDocuments()

            return snapshot.documents.compactMap { document in
                try? document.data(as: Recipe.self)
            }
        } catch {
            errorMessage = "お気に入りの取得に失敗しました: \(error.localizedDescription)"
            return []
        }
    }
}

// MARK: - Share Extension用の拡張

extension FirebaseService {
    /// Share Extensionからレシピを追加（App Group経由）
    /// - Parameters:
    ///   - url: 共有されたURL
    ///   - title: レシピのタイトル
    static func addRecipeFromShareExtension(url: String, title: String) async -> Bool {
        // App Group経由でメインアプリにデータを渡す
        let sharedDefaults = UserDefaults(suiteName: "group.com.example.cookingmemo")

        // 共有データを保存
        let sharedData: [String: Any] = [
            "url": url,
            "title": title,
            "timestamp": Date().timeIntervalSince1970
        ]

        sharedDefaults?.set(sharedData, forKey: "pendingRecipe")
        sharedDefaults?.synchronize()

        return true
    }
}
