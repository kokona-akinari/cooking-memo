//
//  ContentView.swift
//  CookingMemo
//
//  メインのコンテンツビュー - アプリのルートビュー
//

import SwiftUI

struct ContentView: View {
    var body: some View {
        // ナビゲーションスタックでレシピ一覧を表示
        NavigationStack {
            RecipeListView()
        }
    }
}

#Preview {
    ContentView()
}
