//
//  RecipeDetailView.swift
//  CookingMemo
//
//  レシピ詳細画面 - レシピの詳細情報を表示・編集
//

import SwiftUI

struct RecipeDetailView: View {
    // 表示するレシピ
    let recipe: Recipe

    // 編集モード用の状態
    @State private var isEditing = false
    @State private var editedTitle: String = ""
    @State private var editedMemo: String = ""
    @State private var editedTags: String = ""
    @State private var isFavorite: Bool = false

    // Firebaseサービス
    @StateObject private var firebaseService = FirebaseService()

    // 環境変数（画面を閉じる用）
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                // サムネイル画像
                thumbnailSection

                // タイトルセクション
                titleSection

                // 元URLセクション
                sourceUrlSection

                // メモセクション
                memoSection

                // タグセクション
                tagsSection

                // アクションボタン
                actionButtons
            }
            .padding()
        }
        .navigationTitle("レシピ詳細")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            // 編集/完了ボタン
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(isEditing ? "完了" : "編集") {
                    if isEditing {
                        saveChanges()
                    }
                    isEditing.toggle()
                }
            }

            // お気に入りボタン
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    toggleFavorite()
                } label: {
                    Image(systemName: isFavorite ? "heart.fill" : "heart")
                        .foregroundColor(isFavorite ? .red : .gray)
                }
            }
        }
        .onAppear {
            // 初期値を設定
            editedTitle = recipe.title
            editedMemo = recipe.memo ?? ""
            editedTags = recipe.tags.joined(separator: ", ")
            isFavorite = recipe.isFavorite
        }
    }

    // MARK: - View Components

    /// サムネイルセクション
    private var thumbnailSection: some View {
        Group {
            if let thumbnailUrl = recipe.thumbnailUrl,
               let url = URL(string: thumbnailUrl) {
                AsyncImage(url: url) { image in
                    image
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                } placeholder: {
                    Rectangle()
                        .fill(Color.gray.opacity(0.3))
                        .aspectRatio(16/9, contentMode: .fit)
                }
                .cornerRadius(12)
            }
        }
    }

    /// タイトルセクション
    private var titleSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("タイトル")
                .font(.caption)
                .foregroundColor(.secondary)

            if isEditing {
                TextField("レシピ名", text: $editedTitle)
                    .textFieldStyle(.roundedBorder)
            } else {
                Text(recipe.title)
                    .font(.title2)
                    .fontWeight(.bold)
            }
        }
    }

    /// 元URLセクション
    private var sourceUrlSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("元のレシピ")
                .font(.caption)
                .foregroundColor(.secondary)

            // タップでSafariを開く
            Link(destination: URL(string: recipe.sourceUrl) ?? URL(string: "https://example.com")!) {
                HStack {
                    Image(systemName: "link")
                    Text("レシピを見る")
                }
                .foregroundColor(.blue)
            }
        }
    }

    /// メモセクション
    private var memoSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("メモ")
                .font(.caption)
                .foregroundColor(.secondary)

            if isEditing {
                TextEditor(text: $editedMemo)
                    .frame(minHeight: 100)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(Color.gray.opacity(0.3), lineWidth: 1)
                    )
            } else {
                Text(recipe.memo?.isEmpty == false ? recipe.memo! : "メモなし")
                    .foregroundColor(recipe.memo?.isEmpty == false ? .primary : .secondary)
            }
        }
    }

    /// タグセクション
    private var tagsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("タグ")
                .font(.caption)
                .foregroundColor(.secondary)

            if isEditing {
                TextField("タグ（カンマ区切り）", text: $editedTags)
                    .textFieldStyle(.roundedBorder)
            } else {
                if recipe.tags.isEmpty {
                    Text("タグなし")
                        .foregroundColor(.secondary)
                } else {
                    // タグをチップ形式で表示
                    FlowLayout(spacing: 8) {
                        ForEach(recipe.tags, id: \.self) { tag in
                            Text(tag)
                                .font(.caption)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(Color.blue.opacity(0.1))
                                .foregroundColor(.blue)
                                .cornerRadius(16)
                        }
                    }
                }
            }
        }
    }

    /// アクションボタン
    private var actionButtons: some View {
        VStack(spacing: 12) {
            // 元のレシピを開くボタン
            Button {
                if let url = URL(string: recipe.sourceUrl) {
                    UIApplication.shared.open(url)
                }
            } label: {
                Label("レシピサイトを開く", systemImage: "safari")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)

            // シェアボタン
            ShareLink(item: URL(string: recipe.sourceUrl)!) {
                Label("シェア", systemImage: "square.and.arrow.up")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
        }
        .padding(.top, 16)
    }

    // MARK: - Actions

    /// 変更を保存
    private func saveChanges() {
        Task {
            var updatedRecipe = recipe
            updatedRecipe.title = editedTitle
            updatedRecipe.memo = editedMemo.isEmpty ? nil : editedMemo
            updatedRecipe.tags = editedTags
                .split(separator: ",")
                .map { $0.trimmingCharacters(in: .whitespaces) }
                .filter { !$0.isEmpty }
            updatedRecipe.isFavorite = isFavorite

            await firebaseService.updateRecipe(updatedRecipe)
        }
    }

    /// お気に入り切り替え
    private func toggleFavorite() {
        isFavorite.toggle()
        if !isEditing {
            saveChanges()
        }
    }
}

/// FlowLayout - タグをフロー形式で表示するためのカスタムレイアウト
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let result = arrangeSubviews(proposal: proposal, subviews: subviews)
        return result.size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = arrangeSubviews(proposal: proposal, subviews: subviews)
        for (index, frame) in result.frames.enumerated() {
            subviews[index].place(at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY), proposal: .unspecified)
        }
    }

    private func arrangeSubviews(proposal: ProposedViewSize, subviews: Subviews) -> (size: CGSize, frames: [CGRect]) {
        let maxWidth = proposal.width ?? .infinity
        var frames: [CGRect] = []
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > maxWidth && x > 0 {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            frames.append(CGRect(origin: CGPoint(x: x, y: y), size: size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }

        return (CGSize(width: maxWidth, height: y + rowHeight), frames)
    }
}

#Preview {
    NavigationStack {
        RecipeDetailView(recipe: Recipe.sampleRecipes[0])
    }
}
