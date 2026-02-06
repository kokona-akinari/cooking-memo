//
//  RecipeListView.swift
//  CookingMemo
//
//  レシピ一覧画面 - 保存したレシピを一覧表示
//

import SwiftUI

struct RecipeListView: View {
    // Firebaseサービスのインスタンス
    @StateObject private var firebaseService = FirebaseService()

    // 検索テキスト
    @State private var searchText = ""

    var body: some View {
        List {
            // レシピ一覧を表示
            ForEach(filteredRecipes) { recipe in
                NavigationLink(destination: RecipeDetailView(recipe: recipe)) {
                    RecipeRowView(recipe: recipe)
                }
            }
            .onDelete(perform: deleteRecipes)
        }
        .navigationTitle("レシピ一覧")
        .searchable(text: $searchText, prompt: "レシピを検索")
        .toolbar {
            // 編集ボタン
            ToolbarItem(placement: .navigationBarTrailing) {
                EditButton()
            }
        }
        .refreshable {
            // プルトゥリフレッシュでレシピを再読み込み
            await firebaseService.fetchRecipes()
        }
        .task {
            // 画面表示時にレシピを読み込み
            await firebaseService.fetchRecipes()
        }
    }

    /// 検索フィルター適用後のレシピ一覧
    private var filteredRecipes: [Recipe] {
        if searchText.isEmpty {
            return firebaseService.recipes
        } else {
            return firebaseService.recipes.filter { recipe in
                recipe.title.localizedCaseInsensitiveContains(searchText) ||
                recipe.tags.contains { $0.localizedCaseInsensitiveContains(searchText) }
            }
        }
    }

    /// レシピを削除
    private func deleteRecipes(at offsets: IndexSet) {
        Task {
            for index in offsets {
                let recipe = filteredRecipes[index]
                await firebaseService.deleteRecipe(recipe)
            }
        }
    }
}

/// レシピ行のビュー（一覧表示用）
struct RecipeRowView: View {
    let recipe: Recipe

    var body: some View {
        HStack {
            // サムネイル画像（あれば表示）
            if let thumbnailUrl = recipe.thumbnailUrl,
               let url = URL(string: thumbnailUrl) {
                AsyncImage(url: url) { image in
                    image
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                } placeholder: {
                    Rectangle()
                        .fill(Color.gray.opacity(0.3))
                }
                .frame(width: 60, height: 60)
                .cornerRadius(8)
            } else {
                // サムネイルがない場合のプレースホルダー
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.gray.opacity(0.3))
                    .frame(width: 60, height: 60)
                    .overlay {
                        Image(systemName: "fork.knife")
                            .foregroundColor(.gray)
                    }
            }

            VStack(alignment: .leading, spacing: 4) {
                // タイトル
                Text(recipe.title)
                    .font(.headline)
                    .lineLimit(1)

                // タグ
                if !recipe.tags.isEmpty {
                    Text(recipe.tags.joined(separator: ", "))
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
            }

            Spacer()

            // お気に入りアイコン
            if recipe.isFavorite {
                Image(systemName: "heart.fill")
                    .foregroundColor(.red)
            }
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    NavigationStack {
        RecipeListView()
    }
}
