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

    // アラート表示用
    @State private var showAlert = false
    @State private var alertMessage = ""

    var body: some View {
        Group {
            if firebaseService.recipes.isEmpty && !firebaseService.isLoading {
                // 空の状態
                EmptyListMascotView(
                    title: "まだレシピがありません",
                    subtitle: "レシピを追加して始めましょう"
                )
            } else {
                List {
                    // 猫ちゃんのひとことアドバイス
                    MascotTipView(recipeCount: filteredRecipes.count)
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                        .listRowInsets(EdgeInsets(top: 12, leading: 20, bottom: 4, trailing: 20))

                    ForEach(filteredRecipes) { recipe in
                        NavigationLink(destination: RecipeDetailView(recipe: recipe)) {
                            RecipeRowView(recipe: recipe)
                        }
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                        .listRowInsets(EdgeInsets(top: 4, leading: 20, bottom: 4, trailing: 20))
                    }
                    .onDelete(perform: deleteRecipes)
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.creamWhite)
        .navigationTitle("レシピ一覧")
        .searchable(text: $searchText, prompt: "レシピを検索")
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                HStack(spacing: 16) {
                    // サンプルデータ追加ボタン
                    Button {
                        Task {
                            await addSampleRecipes()
                        }
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .foregroundColor(.white)
                    }

                    EditButton()
                        .foregroundColor(.white)
                }
            }
        }
        .refreshable {
            await firebaseService.fetchRecipes()
        }
        .task {
            await firebaseService.fetchRecipes()
        }
        .overlay {
            if firebaseService.isLoading {
                LoadingMascotView(message: "読み込み中...")
            }
        }
        .alert("お知らせ", isPresented: $showAlert) {
            Button("OK") {}
        } message: {
            Text(alertMessage)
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

    /// サンプルレシピを追加
    private func addSampleRecipes() async {
        let sampleRecipes = [
            Recipe(
                userId: "",
                title: "本格麻婆豆腐",
                sourceUrl: "https://cookpad.com/recipe/12345",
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
                userId: "",
                title: "チンジャオロース",
                sourceUrl: "https://cookpad.com/recipe/23456",
                thumbnailUrl: "https://images.unsplash.com/photo-1603133872878-684f208fb84b?w=800",
                memo: "ピーマンはシャキシャキ感を残すのがコツ。強火で手早く炒めましょう。",
                tags: ["中華", "牛肉", "ピーマン"],
                isFavorite: false,
                cookingTime: 20,
                servings: 2,
                ingredients: [
                    Ingredient(name: "牛もも肉（薄切り）", amount: "200g"),
                    Ingredient(name: "ピーマン", amount: "4個"),
                    Ingredient(name: "たけのこ水煮", amount: "100g"),
                    Ingredient(name: "醤油", amount: "大さじ2"),
                    Ingredient(name: "オイスターソース", amount: "大さじ1"),
                    Ingredient(name: "酒", amount: "大さじ1"),
                    Ingredient(name: "片栗粉", amount: "大さじ1"),
                    Ingredient(name: "サラダ油", amount: "大さじ2")
                ],
                steps: [
                    CookingStep(stepNumber: 1, description: "牛肉を細切りにし、醤油・酒・片栗粉で下味をつける。"),
                    CookingStep(stepNumber: 2, description: "ピーマンとたけのこを細切りにする。"),
                    CookingStep(stepNumber: 3, description: "フライパンに油を熱し、牛肉を炒めて取り出す。"),
                    CookingStep(stepNumber: 4, description: "同じフライパンでピーマンとたけのこを強火で炒める。"),
                    CookingStep(stepNumber: 5, description: "牛肉を戻し、オイスターソースで味を調えて完成。")
                ]
            ),
            Recipe(
                userId: "",
                title: "海老チリ",
                sourceUrl: "https://cookpad.com/recipe/34567",
                thumbnailUrl: "https://images.unsplash.com/photo-1625938145744-e380515399bf?w=800",
                memo: "海老は片栗粉でもみ洗いすると臭みが取れる。プリプリ食感のコツ！",
                tags: ["中華", "海老", "辛い"],
                isFavorite: true,
                cookingTime: 30,
                servings: 2,
                ingredients: [
                    Ingredient(name: "むき海老", amount: "200g"),
                    Ingredient(name: "長ネギ", amount: "1/2本"),
                    Ingredient(name: "にんにく", amount: "1片"),
                    Ingredient(name: "生姜", amount: "1片"),
                    Ingredient(name: "豆板醤", amount: "小さじ1"),
                    Ingredient(name: "ケチャップ", amount: "大さじ3"),
                    Ingredient(name: "鶏がらスープ", amount: "100ml"),
                    Ingredient(name: "片栗粉", amount: "大さじ1"),
                    Ingredient(name: "卵", amount: "1個"),
                    Ingredient(name: "サラダ油", amount: "大さじ2")
                ],
                steps: [
                    CookingStep(stepNumber: 1, description: "海老は背わたを取り、片栗粉でもみ洗いして水気を拭く。"),
                    CookingStep(stepNumber: 2, description: "海老に片栗粉をまぶしておく。"),
                    CookingStep(stepNumber: 3, description: "にんにく、生姜、長ネギをみじん切りにする。"),
                    CookingStep(stepNumber: 4, description: "フライパンに油を熱し、海老を炒めて取り出す。"),
                    CookingStep(stepNumber: 5, description: "にんにく、生姜、豆板醤を炒め香りを出す。"),
                    CookingStep(stepNumber: 6, description: "ケチャップと鶏がらスープを加えて煮立たせる。"),
                    CookingStep(stepNumber: 7, description: "海老を戻し、溶き卵を回し入れてふんわり混ぜる。"),
                    CookingStep(stepNumber: 8, description: "長ネギを散らして完成。")
                ]
            ),
            Recipe(
                userId: "",
                title: "酢豚",
                sourceUrl: "https://cookpad.com/recipe/45678",
                thumbnailUrl: "https://images.unsplash.com/photo-1529692236671-f1f6cf9683ba?w=800",
                memo: "野菜は大きめに切って、彩りよく仕上げましょう。",
                tags: ["中華", "豚肉", "甘酢"],
                isFavorite: false,
                cookingTime: 35,
                servings: 3,
                ingredients: [
                    Ingredient(name: "豚こま切れ肉", amount: "300g"),
                    Ingredient(name: "玉ねぎ", amount: "1個"),
                    Ingredient(name: "ピーマン", amount: "2個"),
                    Ingredient(name: "にんじん", amount: "1/2本"),
                    Ingredient(name: "ケチャップ", amount: "大さじ3"),
                    Ingredient(name: "酢", amount: "大さじ2"),
                    Ingredient(name: "砂糖", amount: "大さじ2"),
                    Ingredient(name: "醤油", amount: "大さじ1"),
                    Ingredient(name: "片栗粉", amount: "適量"),
                    Ingredient(name: "揚げ油", amount: "適量")
                ],
                steps: [
                    CookingStep(stepNumber: 1, description: "豚肉に塩コショウし、片栗粉をまぶす。"),
                    CookingStep(stepNumber: 2, description: "野菜を一口大に切る。"),
                    CookingStep(stepNumber: 3, description: "170度の油で豚肉を揚げる。"),
                    CookingStep(stepNumber: 4, description: "フライパンで野菜を炒める。"),
                    CookingStep(stepNumber: 5, description: "甘酢あんの調味料を加えて煮立たせる。"),
                    CookingStep(stepNumber: 6, description: "揚げた豚肉を加えて絡める。")
                ]
            ),
            Recipe(
                userId: "",
                title: "手作り餃子",
                sourceUrl: "https://cookpad.com/recipe/56789",
                thumbnailUrl: "https://images.unsplash.com/photo-1496116218417-1a781b1c416c?w=800",
                memo: "皮から手作りすると最高！焼く時は蒸し焼きがポイント。カリッとジューシーに仕上がります。",
                tags: ["中華", "点心", "定番"],
                isFavorite: true,
                cookingTime: 60,
                servings: 4,
                ingredients: [
                    Ingredient(name: "豚ひき肉", amount: "250g"),
                    Ingredient(name: "キャベツ", amount: "200g"),
                    Ingredient(name: "ニラ", amount: "1/2束"),
                    Ingredient(name: "にんにく", amount: "1片"),
                    Ingredient(name: "生姜", amount: "1片"),
                    Ingredient(name: "醤油", amount: "大さじ1"),
                    Ingredient(name: "ごま油", amount: "大さじ1"),
                    Ingredient(name: "餃子の皮", amount: "30枚"),
                    Ingredient(name: "サラダ油", amount: "大さじ2"),
                    Ingredient(name: "水", amount: "100ml")
                ],
                steps: [
                    CookingStep(stepNumber: 1, description: "キャベツをみじん切りにして塩もみし、水気を絞る。"),
                    CookingStep(stepNumber: 2, description: "ニラ、にんにく、生姜もみじん切りにする。"),
                    CookingStep(stepNumber: 3, description: "ボウルに豚ひき肉と全ての具材、調味料を入れてよく混ぜる。"),
                    CookingStep(stepNumber: 4, description: "餃子の皮に適量のあんを乗せ、ひだを作りながら包む。"),
                    CookingStep(stepNumber: 5, description: "フライパンに油を熱し、餃子を並べて中火で焼く。"),
                    CookingStep(stepNumber: 6, description: "底に焼き色がついたら水を加え、蓋をして蒸し焼きにする。"),
                    CookingStep(stepNumber: 7, description: "水分が飛んだら蓋を取り、カリッとなるまで焼いて完成。")
                ]
            )
        ]

        var addedCount = 0
        for recipe in sampleRecipes {
            let result = await firebaseService.addRecipe(recipe)
            if result != nil {
                addedCount += 1
            }
        }

        // 追加後にリストを再取得
        await firebaseService.fetchRecipes()

        if addedCount > 0 {
            alertMessage = "\(addedCount)件のレシピを追加しました！"
        } else if let error = firebaseService.errorMessage {
            alertMessage = "エラー: \(error)"
        } else {
            alertMessage = "レシピを追加できませんでした"
        }
        showAlert = true
    }
}

/// レシピ行のビュー（カード風デザイン）
struct RecipeRowView: View {
    let recipe: Recipe

    var body: some View {
        HStack(spacing: 12) {
            // サムネイル画像
            if let thumbnailUrl = recipe.thumbnailUrl,
               let url = URL(string: thumbnailUrl) {
                AsyncImage(url: url) { image in
                    image
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                } placeholder: {
                    Rectangle()
                        .fill(Color.gray.opacity(0.2))
                        .overlay {
                            ProgressView()
                                .tint(.chineseRed)
                        }
                }
                .frame(width: 70, height: 70)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(Color.chineseRed.opacity(0.3), lineWidth: 1)
                )
            } else {
                // サムネイルがない場合
                RoundedRectangle(cornerRadius: 10)
                    .fill(Color.chineseRed.opacity(0.1))
                    .frame(width: 70, height: 70)
                    .overlay {
                        Image(systemName: "fork.knife")
                            .font(.title2)
                            .foregroundColor(.chineseRed)
                    }
            }

            VStack(alignment: .leading, spacing: 6) {
                // タイトル
                Text(recipe.title)
                    .font(.headline)
                    .fontWeight(.semibold)
                    .foregroundColor(.darkBrown)
                    .lineLimit(1)

                // タグ
                if !recipe.tags.isEmpty {
                    HStack(spacing: 4) {
                        ForEach(recipe.tags.prefix(2), id: \.self) { tag in
                            Text(tag)
                                .font(.caption2)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Color.chineseRed.opacity(0.1))
                                .foregroundColor(.chineseRed)
                                .clipShape(Capsule())
                        }
                        if recipe.tags.count > 2 {
                            Text("+\(recipe.tags.count - 2)")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                    }
                }
            }

            Spacer()

            // お気に入りアイコン（金の星）
            if recipe.isFavorite {
                Image(systemName: "star.fill")
                    .font(.title3)
                    .foregroundColor(.chineseGold)
            }
        }
        .padding(10)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.chineseRed.opacity(0.15), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.05), radius: 3, x: 0, y: 1)
    }
}

#Preview {
    NavigationStack {
        RecipeListView()
    }
}
