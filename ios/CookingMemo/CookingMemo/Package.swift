// swift-tools-version: 5.9
// ============================================================================
// Package.swift - 参照用ファイル
// ============================================================================
//
// 重要: このファイルはXcodeプロジェクトでは直接使用されません。
// Xcodeでの依存関係追加の参照情報として作成しています。
//
// 実際のセットアップ方法は SETUP.md を参照してください。
//
// ============================================================================

import PackageDescription

let package = Package(
    name: "CookingMemo",
    platforms: [
        .iOS(.v16)  // iOS 16以上をサポート
    ],
    products: [
        .library(
            name: "CookingMemo",
            targets: ["CookingMemo"]
        ),
    ],
    dependencies: [
        // =====================================================================
        // Firebase iOS SDK
        // =====================================================================
        // リポジトリ: https://github.com/firebase/firebase-ios-sdk
        // バージョン: 11.0.0以上を推奨（2024年以降の最新版）
        //
        // Xcodeでの追加手順:
        // 1. File > Add Package Dependencies...
        // 2. URLに以下を入力:
        //    https://github.com/firebase/firebase-ios-sdk
        // 3. Dependency Rule: "Up to Next Major Version" を選択
        // 4. バージョンに "11.0.0" を入力
        // 5. 以下のプロダクトを選択:
        //    - FirebaseAuth（認証）
        //    - FirebaseFirestore（データベース）
        //    - FirebaseStorage（ファイルストレージ）
        //    - FirebaseFunctions（Cloud Functions）
        // =====================================================================
        .package(
            url: "https://github.com/firebase/firebase-ios-sdk",
            from: "11.0.0"
        ),

        // =====================================================================
        // Google Sign-In for iOS
        // =====================================================================
        // リポジトリ: https://github.com/google/GoogleSignIn-iOS
        // バージョン: 8.0.0以上を推奨
        //
        // Xcodeでの追加手順:
        // 1. File > Add Package Dependencies...
        // 2. URLに以下を入力:
        //    https://github.com/google/GoogleSignIn-iOS
        // 3. Dependency Rule: "Up to Next Major Version" を選択
        // 4. バージョンに "8.0.0" を入力
        // 5. 以下のプロダクトを選択:
        //    - GoogleSignIn
        //    - GoogleSignInSwift（SwiftUI用）
        // =====================================================================
        .package(
            url: "https://github.com/google/GoogleSignIn-iOS",
            from: "8.0.0"
        ),
    ],
    targets: [
        .target(
            name: "CookingMemo",
            dependencies: [
                // Firebase製品
                .product(name: "FirebaseAuth", package: "firebase-ios-sdk"),
                .product(name: "FirebaseFirestore", package: "firebase-ios-sdk"),
                .product(name: "FirebaseStorage", package: "firebase-ios-sdk"),
                .product(name: "FirebaseFunctions", package: "firebase-ios-sdk"),

                // Google Sign-In
                .product(name: "GoogleSignIn", package: "GoogleSignIn-iOS"),
                .product(name: "GoogleSignInSwift", package: "GoogleSignIn-iOS"),
            ]
        ),
    ]
)

// ============================================================================
// 依存関係の詳細説明
// ============================================================================
//
// 【FirebaseAuth】
// - ユーザー認証機能を提供
// - メール/パスワード認証、Google認証、Apple認証などに対応
// - AuthenticationManager.swift で使用
//
// 【FirebaseFirestore】
// - NoSQLドキュメントデータベース
// - レシピデータの保存・取得に使用
// - FirestoreManager.swift で使用
//
// 【FirebaseStorage】
// - 画像・ファイルのクラウドストレージ
// - レシピ画像の保存に使用
// - StorageManager.swift で使用
//
// 【FirebaseFunctions】
// - Cloud Functionsの呼び出し
// - サーバーサイド処理（URL解析など）に使用
// - FunctionsManager.swift で使用
//
// 【GoogleSignIn / GoogleSignInSwift】
// - Googleアカウントでのサインイン機能
// - SwiftUIとの統合サポート
// - AuthenticationManager.swift で使用
//
// ============================================================================
