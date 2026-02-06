//
//  RecipeDetailView.swift
//  CookingMemo
//
//  レシピ詳細画面 - レシピの詳細情報を表示（アプリ内で完結）
//

import SwiftUI
import UIKit

struct RecipeDetailView: View {
    // 表示するレシピ
    let recipe: Recipe

    // お気に入り状態
    @State private var isFavorite: Bool = false

    // Firebaseサービス
    @StateObject private var firebaseService = FirebaseService()

    // 環境変数
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                // ヒーロー画像（9:16 縦長）
                heroImageSection

                // コンテンツ
                VStack(alignment: .leading, spacing: 24) {
                    // タイトル＆基本情報
                    titleSection

                    // タグ
                    if !recipe.tags.isEmpty {
                        tagsSection
                    }

                    // 金の区切り線
                    GoldDivider()

                    // 材料セクション
                    if !recipe.ingredients.isEmpty {
                        ingredientsSection
                        GoldDivider()
                    }

                    // 調理手順セクション
                    if !recipe.steps.isEmpty {
                        stepsSection
                        GoldDivider()
                    }

                    // メモセクション
                    if let memo = recipe.memo, !memo.isEmpty {
                        memoSection
                        GoldDivider()
                    }

                    // 外部リンクボタン
                    externalLinkSection

                    // 下部スペース
                    Spacer().frame(height: 40)
                }
                .padding(.horizontal, 20)
                .padding(.top, 20)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.creamWhite)
        .ignoresSafeArea(edges: .top)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            // 戻るボタンのスペース確保
            ToolbarItem(placement: .navigationBarLeading) {
                Color.clear.frame(width: 44)
            }

            // お気に入りボタン
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    toggleFavorite()
                } label: {
                    Image(systemName: isFavorite ? "star.fill" : "star")
                        .font(.title3)
                        .foregroundColor(isFavorite ? .chineseGold : .white)
                        .shadow(color: .black.opacity(0.3), radius: 2, x: 0, y: 1)
                }
            }

            // シェアボタン
            ToolbarItem(placement: .navigationBarTrailing) {
                ShareLink(item: URL(string: recipe.sourceUrl)!) {
                    Image(systemName: "square.and.arrow.up")
                        .font(.title3)
                        .foregroundColor(.white)
                        .shadow(color: .black.opacity(0.3), radius: 2, x: 0, y: 1)
                }
            }
        }
        .onAppear {
            isFavorite = recipe.isFavorite
        }
    }

    // MARK: - ヒーロー画像セクション（9:16縦長）
    private var heroImageSection: some View {
        ZStack(alignment: .bottom) {
            // 画像
            if let thumbnailUrl = recipe.thumbnailUrl,
               let url = URL(string: thumbnailUrl) {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .empty:
                        Rectangle()
                            .fill(Color.chineseRed.opacity(0.1))
                            .overlay {
                                ProgressView()
                                    .tint(.chineseRed)
                                    .scaleEffect(1.5)
                            }
                    case .success(let image):
                        image
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                    case .failure:
                        placeholderImage
                    @unknown default:
                        placeholderImage
                    }
                }
                .frame(width: UIScreen.main.bounds.width)
                .frame(height: UIScreen.main.bounds.width * 16 / 9) // 9:16 = width * 16/9
                .clipped()
            } else {
                placeholderImage
                    .frame(width: UIScreen.main.bounds.width)
                    .frame(height: UIScreen.main.bounds.width * 16 / 9)
            }

            // グラデーションオーバーレイ（下部）
            LinearGradient(
                colors: [
                    Color.black.opacity(0),
                    Color.black.opacity(0.3),
                    Color.black.opacity(0.6)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: 150)

            // 画像下部の装飾（波形）
            WaveShape()
                .fill(Color.creamWhite)
                .frame(height: 30)
        }
    }

    // プレースホルダー画像
    private var placeholderImage: some View {
        Rectangle()
            .fill(
                LinearGradient(
                    colors: [Color.chineseRed.opacity(0.3), Color.chineseRed.opacity(0.1)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .overlay {
                VStack(spacing: 12) {
                    Image(systemName: "fork.knife.circle.fill")
                        .font(.system(size: 60))
                        .foregroundColor(.chineseRed.opacity(0.5))
                    Text("画像なし")
                        .font(.caption)
                        .foregroundColor(.chineseRed.opacity(0.5))
                }
            }
    }

    // MARK: - タイトルセクション
    private var titleSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            // タイトル
            Text(recipe.title)
                .font(.title)
                .fontWeight(.bold)
                .foregroundColor(.darkBrown)

            // 調理時間・人数
            HStack(spacing: 20) {
                if let time = recipe.cookingTime {
                    HStack(spacing: 6) {
                        Image(systemName: "clock.fill")
                            .foregroundColor(.chineseRed)
                        Text("\(time)分")
                            .foregroundColor(.darkBrown)
                    }
                    .font(.subheadline)
                }

                if let servings = recipe.servings {
                    HStack(spacing: 6) {
                        Image(systemName: "person.2.fill")
                            .foregroundColor(.chineseRed)
                        Text("\(servings)人前")
                            .foregroundColor(.darkBrown)
                    }
                    .font(.subheadline)
                }

                Spacer()

                // お気に入りバッジ
                if isFavorite {
                    HStack(spacing: 4) {
                        Image(systemName: "star.fill")
                            .foregroundColor(.chineseGold)
                        Text("お気に入り")
                            .foregroundColor(.chineseGold)
                    }
                    .font(.caption)
                    .fontWeight(.semibold)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.chineseGold.opacity(0.15))
                    .clipShape(Capsule())
                }
            }
        }
    }

    // MARK: - タグセクション
    private var tagsSection: some View {
        FlowLayout(spacing: 8) {
            ForEach(recipe.tags, id: \.self) { tag in
                Text(tag)
                    .chineseTagStyle()
            }
        }
    }

    // MARK: - 材料セクション
    private var ingredientsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            // セクションヘッダー
            HStack {
                Image(systemName: "basket.fill")
                    .foregroundColor(.chineseRed)
                Text("材料")
                    .font(.title3)
                    .fontWeight(.bold)
                    .foregroundColor(.darkBrown)

                if let servings = recipe.servings {
                    Text("（\(servings)人前）")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }

                Spacer()
            }

            // 材料リスト
            VStack(spacing: 0) {
                ForEach(Array(recipe.ingredients.enumerated()), id: \.element.name) { index, ingredient in
                    HStack {
                        Text(ingredient.name)
                            .foregroundColor(.darkBrown)
                        Spacer()
                        Text(ingredient.amount)
                            .foregroundColor(.secondary)
                    }
                    .padding(.vertical, 12)
                    .padding(.horizontal, 16)
                    .background(index % 2 == 0 ? Color.white : Color.creamWhite)

                    if index < recipe.ingredients.count - 1 {
                        Divider()
                            .background(Color.chineseRed.opacity(0.1))
                    }
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.chineseRed.opacity(0.2), lineWidth: 1)
            )
        }
    }

    // MARK: - 調理手順セクション
    private var stepsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            // セクションヘッダー
            HStack {
                Image(systemName: "list.number")
                    .foregroundColor(.chineseRed)
                Text("作り方")
                    .font(.title3)
                    .fontWeight(.bold)
                    .foregroundColor(.darkBrown)
                Spacer()
            }

            // 手順リスト
            VStack(spacing: 16) {
                ForEach(recipe.steps, id: \.stepNumber) { step in
                    HStack(alignment: .top, spacing: 16) {
                        // 手順番号（丸い赤背景）
                        ZStack {
                            Circle()
                                .fill(Color.chineseRed)
                                .frame(width: 32, height: 32)
                            Text("\(step.stepNumber)")
                                .font(.subheadline)
                                .fontWeight(.bold)
                                .foregroundColor(.white)
                        }

                        // 手順説明
                        Text(step.description)
                            .font(.body)
                            .foregroundColor(.darkBrown)
                            .lineSpacing(4)
                            .fixedSize(horizontal: false, vertical: true)

                        Spacer(minLength: 0)
                    }
                    .padding(16)
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.chineseRed.opacity(0.15), lineWidth: 1)
                    )
                    .shadow(color: .black.opacity(0.03), radius: 4, x: 0, y: 2)
                }
            }
        }
    }

    // MARK: - メモセクション
    private var memoSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            // セクションヘッダー
            HStack {
                Image(systemName: "note.text")
                    .foregroundColor(.chineseGold)
                Text("メモ")
                    .font(.title3)
                    .fontWeight(.bold)
                    .foregroundColor(.darkBrown)
                Spacer()
            }

            // メモ内容
            Text(recipe.memo ?? "")
                .font(.body)
                .foregroundColor(.darkBrown)
                .lineSpacing(4)
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.chineseGold.opacity(0.08))
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.chineseGold.opacity(0.3), lineWidth: 1)
                )
        }
    }

    // MARK: - 外部リンクセクション
    private var externalLinkSection: some View {
        VStack(spacing: 12) {
            // 参照元サイトへのリンク
            Button {
                if let url = URL(string: recipe.sourceUrl) {
                    UIApplication.shared.open(url)
                }
            } label: {
                HStack {
                    Image(systemName: "safari")
                    Text("元のレシピサイトを見る")
                    Spacer()
                    Image(systemName: "arrow.up.right")
                        .font(.caption)
                }
            }
            .buttonStyle(WhiteButtonStyle())

            // URL表示
            Text(recipe.sourceUrl)
                .font(.caption2)
                .foregroundColor(.secondary)
                .lineLimit(1)
                .truncationMode(.middle)
        }
    }

    // MARK: - Actions
    private func toggleFavorite() {
        isFavorite.toggle()
        Task {
            var updatedRecipe = recipe
            updatedRecipe.isFavorite = isFavorite
            await firebaseService.updateRecipe(updatedRecipe)
        }
    }
}

// MARK: - 波形シェイプ（画像下部の装飾）
struct WaveShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 0, y: rect.height))
        path.addLine(to: CGPoint(x: 0, y: rect.height * 0.5))

        // 緩やかな波形
        path.addCurve(
            to: CGPoint(x: rect.width, y: rect.height * 0.5),
            control1: CGPoint(x: rect.width * 0.3, y: 0),
            control2: CGPoint(x: rect.width * 0.7, y: rect.height)
        )

        path.addLine(to: CGPoint(x: rect.width, y: rect.height))
        path.closeSubpath()
        return path
    }
}

// MARK: - FlowLayout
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
