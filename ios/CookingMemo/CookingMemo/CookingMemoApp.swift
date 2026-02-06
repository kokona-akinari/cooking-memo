//
//  CookingMemoApp.swift
//  CookingMemo
//
//  SwiftUIアプリのエントリーポイント
//

import SwiftUI
import FirebaseCore

// Firebaseの初期化を行うAppDelegate
class AppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey : Any]? = nil) -> Bool {
        // Firebaseを初期化
        FirebaseApp.configure()
        return true
    }
}

@main
struct CookingMemoApp: App {
    // AppDelegateをSwiftUIに接続
    @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate

    // 認証サービスのインスタンスを保持
    @StateObject private var authService = AuthService()

    var body: some Scene {
        WindowGroup {
            // AuthViewをルートビューとして使用し、AuthServiceを環境オブジェクトとして注入
            AuthView()
                .environmentObject(authService)
        }
    }
}
