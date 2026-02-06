# CookingMemo iOS アプリ セットアップガイド

このドキュメントでは、CookingMemo iOSアプリをXcodeでセットアップする手順を詳しく説明します。

## 目次

1. [前提条件](#1-前提条件)
2. [プロジェクトを開く](#2-プロジェクトを開く)
3. [Swift Package Managerでの依存関係追加](#3-swift-package-managerでの依存関係追加)
4. [GoogleService-Info.plistの配置](#4-googleservice-infoplistの配置)
5. [URL Schemeの設定](#5-url-schemeの設定)
6. [App Groupの設定](#6-app-groupの設定)
7. [Share Extensionの設定](#7-share-extensionの設定)
8. [ビルドと実行](#8-ビルドと実行)
9. [トラブルシューティング](#9-トラブルシューティング)

---

## 1. 前提条件

### 必要な環境

| 項目 | 要件 |
|------|------|
| macOS | Ventura 13.0以上 |
| Xcode | 15.0以上 |
| iOS | 16.0以上（ターゲット） |
| Apple Developer Program | 必須（Share Extension使用のため） |

### 事前準備

- [ ] Firebaseプロジェクトの作成完了
- [ ] Firebase ConsoleでiOSアプリの登録完了
- [ ] Google Cloud ConsoleでOAuth 2.0クライアントIDの作成完了
- [ ] `GoogleService-Info.plist`のダウンロード完了

---

## 2. プロジェクトを開く

```bash
# ターミナルでプロジェクトディレクトリに移動
cd /Users/apple/workspace/cooking_memo/ios/CookingMemo

# Xcodeでプロジェクトを開く
open CookingMemo.xcodeproj
```

---

## 3. Swift Package Managerでの依存関係追加

### 3.1 Firebase iOS SDKの追加

1. Xcodeのメニューから **File** > **Add Package Dependencies...** を選択

2. 検索フィールドに以下のURLを入力：
   ```
   https://github.com/firebase/firebase-ios-sdk
   ```

3. パッケージ設定を行う：
   - **Dependency Rule**: `Up to Next Major Version`
   - **Version**: `11.0.0`

4. **Add Package** ボタンをクリック

5. パッケージプロダクトの選択画面で、以下を選択：

   | プロダクト | 用途 | ターゲット |
   |-----------|------|-----------|
   | ✅ FirebaseAuth | ユーザー認証 | CookingMemo, ShareExtension |
   | ✅ FirebaseFirestore | データベース | CookingMemo, ShareExtension |
   | ✅ FirebaseStorage | 画像ストレージ | CookingMemo, ShareExtension |
   | ✅ FirebaseFunctions | Cloud Functions | CookingMemo |

6. **Add Package** をクリックして完了

### 3.2 Google Sign-In SDKの追加

1. 再度 **File** > **Add Package Dependencies...** を選択

2. 検索フィールドに以下のURLを入力：
   ```
   https://github.com/google/GoogleSignIn-iOS
   ```

3. パッケージ設定を行う：
   - **Dependency Rule**: `Up to Next Major Version`
   - **Version**: `8.0.0`

4. **Add Package** ボタンをクリック

5. パッケージプロダクトの選択画面で、以下を選択：

   | プロダクト | 用途 | ターゲット |
   |-----------|------|-----------|
   | ✅ GoogleSignIn | Google認証 | CookingMemo |
   | ✅ GoogleSignInSwift | SwiftUI統合 | CookingMemo |

6. **Add Package** をクリックして完了

### 3.3 追加されたパッケージの確認

プロジェクトナビゲーターの **Package Dependencies** セクションに以下が表示されていることを確認：

```
📦 Package Dependencies
├── 📦 firebase-ios-sdk
└── 📦 GoogleSignIn-iOS
```

---

## 4. GoogleService-Info.plistの配置

### 4.1 ファイルの取得

1. [Firebase Console](https://console.firebase.google.com/) にアクセス
2. プロジェクトを選択
3. **プロジェクトの設定** （歯車アイコン）をクリック
4. **全般** タブで、iOSアプリの設定セクションを見つける
5. **GoogleService-Info.plist** をダウンロード

### 4.2 メインアプリへの配置

1. ダウンロードした `GoogleService-Info.plist` をFinderで開く

2. Xcodeのプロジェクトナビゲーターで、以下のフォルダを選択：
   ```
   CookingMemo/
   └── CookingMemo/
       └── Resources/  ← ここに配置
   ```

3. `GoogleService-Info.plist` をResourcesフォルダにドラッグ＆ドロップ

4. ダイアログが表示されたら、以下の設定で追加：
   - ✅ **Copy items if needed**
   - ✅ **Create folder references**
   - **Add to targets**: ✅ CookingMemo

### 4.3 Share Extensionへの配置

Share ExtensionでもFirebaseを使用するため、同じファイルを追加：

1. プロジェクトナビゲーターで `ShareExtension` フォルダを選択

2. 同じ `GoogleService-Info.plist` をドラッグ＆ドロップ

3. ダイアログで以下を設定：
   - ✅ **Copy items if needed**
   - **Add to targets**: ✅ ShareExtension

### 4.4 plistの内容確認

`GoogleService-Info.plist` には以下のキーが含まれている必要があります：

```xml
<key>CLIENT_ID</key>
<string>xxxxxxxxxxxx.apps.googleusercontent.com</string>

<key>REVERSED_CLIENT_ID</key>
<string>com.googleusercontent.apps.xxxxxxxxxxxx</string>

<key>BUNDLE_ID</key>
<string>com.yourcompany.CookingMemo</string>
```

> ⚠️ **重要**: `REVERSED_CLIENT_ID` は次のURL Scheme設定で使用します。

---

## 5. URL Schemeの設定

Google Sign-Inのコールバックを処理するため、URL Schemeの設定が必要です。

### 5.1 Info.plistでの設定

1. プロジェクトナビゲーターで `CookingMemo/Info.plist` を選択

2. 右クリック > **Open As** > **Source Code** を選択

3. `<dict>` タグ内に以下を追加：

```xml
<key>CFBundleURLTypes</key>
<array>
    <dict>
        <key>CFBundleTypeRole</key>
        <string>Editor</string>
        <key>CFBundleURLName</key>
        <string>Google Sign-In</string>
        <key>CFBundleURLSchemes</key>
        <array>
            <!-- GoogleService-Info.plist の REVERSED_CLIENT_ID の値 -->
            <string>com.googleusercontent.apps.YOUR_CLIENT_ID</string>
        </array>
    </dict>
</array>
```

### 5.2 Xcodeのターゲット設定での確認

1. プロジェクトナビゲーターで **CookingMemo** プロジェクトを選択
2. **TARGETS** > **CookingMemo** を選択
3. **Info** タブを開く
4. **URL Types** セクションを展開
5. 以下の設定を確認：

| 項目 | 値 |
|------|-----|
| Identifier | `Google Sign-In` |
| URL Schemes | `com.googleusercontent.apps.YOUR_CLIENT_ID` |
| Role | `Editor` |

---

## 6. App Groupの設定

メインアプリとShare Extension間でデータを共有するため、App Groupを設定します。

### 6.1 App Groupの有効化（メインアプリ）

1. プロジェクトナビゲーターで **CookingMemo** プロジェクトを選択
2. **TARGETS** > **CookingMemo** を選択
3. **Signing & Capabilities** タブを開く
4. 左上の **+ Capability** ボタンをクリック
5. リストから **App Groups** を選択して追加
6. App Groupsセクションで **+** ボタンをクリック
7. 以下の形式でグループIDを入力：
   ```
   group.com.yourcompany.CookingMemo
   ```
8. **OK** をクリック

### 6.2 App Groupの有効化（Share Extension）

1. **TARGETS** > **ShareExtension** を選択
2. **Signing & Capabilities** タブを開く
3. **+ Capability** > **App Groups** を追加
4. 同じApp Group IDを選択：
   ```
   group.com.yourcompany.CookingMemo
   ```

### 6.3 App Group IDの使用

コード内でApp Groupを使用する際は、以下のように記述します：

```swift
// UserDefaultsの共有
let sharedDefaults = UserDefaults(suiteName: "group.com.yourcompany.CookingMemo")

// ファイルコンテナの共有
let containerURL = FileManager.default.containerURL(
    forSecurityApplicationGroupIdentifier: "group.com.yourcompany.CookingMemo"
)
```

---

## 7. Share Extensionの設定

### 7.1 Share Extensionターゲットの作成（未作成の場合）

1. **File** > **New** > **Target...** を選択
2. **iOS** > **Share Extension** を選択
3. **Next** をクリック
4. 以下の情報を入力：

| 項目 | 値 |
|------|-----|
| Product Name | `ShareExtension` |
| Team | 開発チームを選択 |
| Language | `Swift` |
| Include UI Extension | ✅ チェックを入れる |

5. **Finish** をクリック
6. 「Activate scheme?」と聞かれたら **Cancel** を選択

### 7.2 Share Extensionの Info.plist 設定

1. `ShareExtension/Info.plist` を開く
2. `NSExtension` キー内に以下を設定：

```xml
<key>NSExtension</key>
<dict>
    <key>NSExtensionAttributes</key>
    <dict>
        <key>NSExtensionActivationRule</key>
        <dict>
            <!-- URLを共有対象として許可 -->
            <key>NSExtensionActivationSupportsWebURLWithMaxCount</key>
            <integer>1</integer>
            <!-- 画像を共有対象として許可 -->
            <key>NSExtensionActivationSupportsImageWithMaxCount</key>
            <integer>10</integer>
            <!-- テキストを共有対象として許可 -->
            <key>NSExtensionActivationSupportsText</key>
            <true/>
        </dict>
    </dict>
    <key>NSExtensionMainStoryboard</key>
    <string>MainInterface</string>
    <key>NSExtensionPointIdentifier</key>
    <string>com.apple.share-services</string>
</dict>
```

### 7.3 Share ExtensionへのFramework追加

1. **TARGETS** > **ShareExtension** を選択
2. **General** タブを開く
3. **Frameworks, Libraries, and Embedded Content** セクションで **+** をクリック
4. 以下のフレームワークを追加：
   - FirebaseAuth
   - FirebaseFirestore
   - FirebaseStorage

### 7.4 Share ExtensionのBundle Identifier設定

Bundle Identifierは以下の形式にする必要があります：

```
メインアプリ: com.yourcompany.CookingMemo
Share Extension: com.yourcompany.CookingMemo.ShareExtension
```

設定場所: **TARGETS** > **ShareExtension** > **General** > **Identity**

---

## 8. ビルドと実行

### 8.1 ビルド設定の確認

1. Xcodeツールバーでターゲットデバイスを選択
2. **Product** > **Build** (⌘B) でビルド

### 8.2 よくあるビルドエラーと対処

#### エラー: "No such module 'Firebase'"
→ パッケージ依存関係が正しく追加されていない可能性があります
→ **File** > **Packages** > **Resolve Package Versions** を実行

#### エラー: "Signing for requires a development team"
→ **Signing & Capabilities** でチームを選択

#### エラー: "App Group is not available"
→ Apple Developer Programに登録が必要です

### 8.3 実機でのテスト

Share Extensionはシミュレーターでは完全にテストできません。実機でのテストを推奨します：

1. iPhoneを接続
2. 「信頼」をタップしてMacを信頼
3. Xcodeでデバイスを選択
4. **Product** > **Run** (⌘R)

---

## 9. トラブルシューティング

### Q1: Firebaseの初期化でクラッシュする

**原因**: `GoogleService-Info.plist`が正しく配置されていない

**解決策**:
1. ファイルがプロジェクトに含まれているか確認
2. ターゲットメンバーシップを確認（Build Phases > Copy Bundle Resources）

### Q2: Google Sign-Inのコールバックが動作しない

**原因**: URL Schemeが正しく設定されていない

**解決策**:
1. `REVERSED_CLIENT_ID`の値を再確認
2. Info.plistの設定を確認
3. アプリを完全にアンインストールして再インストール

### Q3: Share Extensionが表示されない

**原因**: Activation Ruleの設定が不適切

**解決策**:
1. Info.plistの`NSExtensionActivationRule`を確認
2. デバイスを再起動
3. 共有メニューで「その他」をタップしてCookingMemoを有効化

### Q4: App Group間でデータが共有されない

**原因**: App Group IDの不一致

**解決策**:
1. 両方のターゲットで同じApp Group IDを使用しているか確認
2. Provisioning Profileを再生成

### Q5: パッケージの解決に失敗する

**原因**: ネットワークの問題またはキャッシュの破損

**解決策**:
```bash
# Xcodeを終了してから以下を実行
rm -rf ~/Library/Caches/org.swift.swiftpm
rm -rf ~/Library/Developer/Xcode/DerivedData

# Xcodeを再起動してResolve Package Versions
```

---

## 参考リンク

- [Firebase iOS クイックスタート](https://firebase.google.com/docs/ios/setup?hl=ja)
- [Google Sign-In for iOS ガイド](https://developers.google.com/identity/sign-in/ios/start)
- [App Extension Programming Guide](https://developer.apple.com/library/archive/documentation/General/Conceptual/ExtensibilityPG/)
- [App Groups Entitlement](https://developer.apple.com/documentation/bundleresources/entitlements/com_apple_security_application-groups)

---

## 更新履歴

| 日付 | バージョン | 変更内容 |
|------|-----------|---------|
| 2025-01-XX | 1.0 | 初版作成 |
