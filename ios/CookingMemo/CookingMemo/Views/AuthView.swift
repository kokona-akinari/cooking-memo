//
//  AuthView.swift
//  CookingMemo
//
//  認証ルートビュー - 認証状態に応じてログイン画面/メイン画面を切り替え
//

import SwiftUI

/// 認証状態に応じて表示を切り替えるルートビュー
struct AuthView: View {
    // 認証サービスのインスタンス（環境オブジェクトとして注入）
    @EnvironmentObject var authService: AuthService

    var body: some View {
        Group {
            // 認証状態によって表示を切り替え
            if authService.isAuthenticated {
                // 認証済み: メイン画面を表示
                MainTabView()
            } else {
                // 未認証: ログイン画面を表示
                LoginView()
            }
        }
        // 認証状態の変化にアニメーションを適用
        .animation(.easeInOut, value: authService.isAuthenticated)
        .onAppear {
            // アプリ起動時にテーマを適用
            AppTheme.configureAppearance()
        }
    }
}

/// メインのタブビュー（認証後に表示）
struct MainTabView: View {
    // 認証サービスのインスタンス（環境オブジェクトとして注入）
    @EnvironmentObject var authService: AuthService

    var body: some View {
        TabView {
            // レシピ一覧タブ
            NavigationStack {
                RecipeListView()
                    .toolbar {
                        // ログアウトボタン
                        ToolbarItem(placement: .navigationBarLeading) {
                            Menu {
                                // ユーザー情報を表示
                                if let email = authService.currentUser?.email {
                                    Text(email)
                                }

                                Divider()

                                // ログアウトボタン
                                Button(role: .destructive) {
                                    authService.signOut()
                                } label: {
                                    Label("ログアウト", systemImage: "rectangle.portrait.and.arrow.right")
                                }
                            } label: {
                                Image(systemName: "person.circle")
                                    .foregroundColor(.white)
                            }
                        }
                    }
                    .chineseNavigationStyle()
            }
            .tabItem {
                Label("レシピ", systemImage: "book")
            }

            // お気に入りタブ
            NavigationStack {
                FavoritesPlaceholderView()
                    .chineseNavigationStyle()
            }
            .tabItem {
                Label("お気に入り", systemImage: "heart")
            }

            // 設定タブ
            NavigationStack {
                SettingsPlaceholderView()
                    .chineseNavigationStyle()
            }
            .tabItem {
                Label("設定", systemImage: "gearshape")
            }
        }
        .tint(.chineseGold)
    }
}

/// お気に入り画面のプレースホルダー
struct FavoritesPlaceholderView: View {
    var body: some View {
        VStack {
            EmptyListMascotView(
                title: "お気に入りはまだありません",
                subtitle: "レシピをお気に入りに追加しましょう"
            )
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.creamWhite)
        .navigationTitle("お気に入り")
    }
}

/// 設定画面のプレースホルダー
struct SettingsPlaceholderView: View {
    // 認証サービスのインスタンス（環境オブジェクトとして注入）
    @EnvironmentObject var authService: AuthService

    var body: some View {
        List {
            // アカウント情報セクション
            Section {
                if let email = authService.currentUser?.email {
                    HStack {
                        Image(systemName: "envelope.fill")
                            .foregroundColor(.chineseRed)
                        Text("メールアドレス")
                        Spacer()
                        Text(email)
                            .foregroundColor(.secondary)
                    }
                }

                Button(role: .destructive) {
                    authService.signOut()
                } label: {
                    HStack {
                        Image(systemName: "rectangle.portrait.and.arrow.right")
                            .foregroundColor(.chineseRed)
                        Text("ログアウト")
                            .foregroundColor(.chineseRed)
                    }
                }
            } header: {
                Text("アカウント")
                    .foregroundColor(.chineseRed)
            }

            // アプリ情報セクション
            Section {
                HStack {
                    Image(systemName: "info.circle.fill")
                        .foregroundColor(.chineseGold)
                    Text("バージョン")
                    Spacer()
                    Text("1.0.0")
                        .foregroundColor(.secondary)
                }
            } header: {
                Text("アプリ情報")
                    .foregroundColor(.chineseRed)
            }
        }
        .scrollContentBackground(.hidden)
        .background(Color.creamWhite)
        .navigationTitle("設定")
    }
}

#Preview("認証済み") {
    AuthView()
        .environmentObject(AuthService())
}

#Preview("未認証") {
    LoginView()
        .environmentObject(AuthService())
}
