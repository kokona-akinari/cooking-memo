//
//  CookingMemoApp.swift
//  CookingMemo
//
//  SwiftUIアプリのエントリーポイント
//

import SwiftUI
import FirebaseCore
import GoogleSignIn

// Firebaseの初期化を行うAppDelegate
class AppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey : Any]? = nil) -> Bool {
        // Firebaseを初期化
        FirebaseApp.configure()

        // Google Sign-Inの設定
        // GoogleService-Info.plistからCLIENT_IDを取得して設定
        if let clientID = FirebaseApp.app()?.options.clientID {
            GIDSignIn.sharedInstance.configuration = GIDConfiguration(clientID: clientID)
        }

        return true
    }

    // Google Sign-InのURLハンドリング
    func application(_ app: UIApplication,
                     open url: URL,
                     options: [UIApplication.OpenURLOptionsKey: Any] = [:]) -> Bool {
        return GIDSignIn.sharedInstance.handle(url)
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
