# Cooking Memo - 料理メモ

料理動画を保存してレシピを自動抽出するiOSアプリです。

## プロジェクト概要

Cooking Memoは、YouTube、TikTok、Instagram、Twitter/X などの料理動画URLを共有するだけで、動画を保存し、AIが自動でレシピ（材料・手順）を抽出してくれるアプリです。

### 主な機能

- 動画URLからの自動レシピ抽出（Claude AI使用）
- 動画のローカル保存（Cloud Storage）
- 材料・調理手順の構造化データ管理
- Share Extension による他アプリからの簡単共有

## 技術スタック

### iOSアプリ

| 技術 | バージョン | 用途 |
|------|-----------|------|
| Swift | 5.x | プログラミング言語 |
| SwiftUI | - | UIフレームワーク |
| Firebase iOS SDK | - | バックエンド連携 |

### バックエンド（Firebase）

| 技術 | バージョン | 用途 |
|------|-----------|------|
| Firebase Cloud Functions | v5.0.0 | サーバーレス処理 |
| Firebase Admin SDK | v12.0.0 | Firebase管理 |
| Firestore | - | データベース |
| Cloud Storage | - | 動画ファイル保存 |
| Firebase Authentication | - | ユーザー認証 |

### AI・動画処理

| 技術 | バージョン | 用途 |
|------|-----------|------|
| Claude API (Anthropic) | v0.30.0 | レシピ抽出AI |
| youtube-dl-exec | v3.0.0 | 動画メタデータ取得・ダウンロード |

### 開発環境

| 技術 | バージョン | 用途 |
|------|-----------|------|
| Node.js | 20.x | Cloud Functions実行環境 |
| TypeScript | v5.4.0 | Cloud Functions開発言語 |
| Xcode | 15.x 以上 | iOS開発IDE |

## ディレクトリ構成

```
cooking_memo/
├── ios/                          # iOSアプリ
│   └── CookingMemo/
│       ├── CookingMemo.xcodeproj/  # Xcodeプロジェクト
│       └── CookingMemo/
│           ├── CookingMemoApp.swift      # アプリエントリーポイント
│           ├── ContentView.swift          # メインビュー
│           ├── Models/
│           │   └── Recipe.swift           # レシピモデル
│           ├── Views/
│           │   ├── RecipeListView.swift   # レシピ一覧画面
│           │   └── RecipeDetailView.swift # レシピ詳細画面
│           ├── Services/
│           │   └── FirebaseService.swift  # Firebase連携サービス
│           └── CookingMemo Share Extension/  # Share Extension
│               └── ShareViewController.swift
│
├── functions/                    # Cloud Functions
│   ├── src/
│   │   └── index.ts              # Cloud Functions メイン
│   ├── package.json              # npm依存関係
│   └── tsconfig.json             # TypeScript設定
│
├── firebase.json                 # Firebase設定
├── firestore.rules               # Firestoreセキュリティルール
├── firestore.indexes.json        # Firestoreインデックス
├── storage.rules                 # Cloud Storageセキュリティルール
├── GoogleService-Info.plist      # Firebase iOS設定ファイル
└── .firebaserc                   # Firebaseプロジェクト設定
```

## セットアップ手順

### 前提条件

以下がインストールされている必要があります：

- **Node.js** 20.x 以上
- **npm** または **yarn**
- **Xcode** 15.x 以上
- **CocoaPods**（必要に応じて）
- **Firebaseプロジェクト**（事前に作成済み）

### 1. リポジトリのクローン

```bash
git clone <repository-url>
cd cooking_memo
```

### 2. Firebase CLIのインストール

```bash
# Firebase CLIをグローバルインストール
npm install -g firebase-tools

# Firebaseにログイン
firebase login

# プロジェクトを選択（.firebasercに設定済みの場合は不要）
firebase use <your-project-id>
```

### 3. Cloud Functionsの依存関係インストール

```bash
cd functions
npm install
cd ..
```

### 4. 環境変数の設定（Claude API Key）

Cloud FunctionsでClaude APIを使用するため、APIキーを設定します。

```bash
# Firebase Functions の環境変数として設定
firebase functions:config:set anthropic.api_key="YOUR_ANTHROPIC_API_KEY"

# 設定を確認
firebase functions:config:get
```

または、Emulator使用時は `.runtimeconfig.json` を `functions/` ディレクトリに作成：

```json
{
  "anthropic": {
    "api_key": "YOUR_ANTHROPIC_API_KEY"
  }
}
```

### 5. iOSアプリのセットアップ

1. `GoogleService-Info.plist` をFirebaseコンソールからダウンロードし、プロジェクトルートに配置
2. Xcodeでプロジェクトを開く：

```bash
open ios/CookingMemo/CookingMemo.xcodeproj
```

3. Signing & Capabilities でチーム・Bundle IDを設定
4. Firebase SDK がSwift Package Managerで追加されていることを確認

## 開発方法

### Firebase Emulatorの起動

ローカル開発環境でFirebaseサービスをエミュレートします。

```bash
# Emulatorを起動（Functions, Firestore, Storage, Auth）
firebase emulators:start

# Functions のみ起動（ビルド付き）
cd functions && npm run serve
```

Emulator UI: http://localhost:4000

| サービス | ポート |
|---------|--------|
| Auth | 9099 |
| Firestore | 8080 |
| Storage | 9199 |
| Functions | 5001 |
| Emulator UI | 4000 |

### Cloud Functionsの開発

```bash
cd functions

# TypeScriptのビルド（ウォッチモード）
npm run build:watch

# Lintの実行
npm run lint
```

### iOSアプリのビルド方法

1. **Xcodeでプロジェクトを開く**
   ```bash
   open ios/CookingMemo/CookingMemo.xcodeproj
   ```

2. **ビルドターゲットを選択**
   - シミュレータ: iPhone 15 Pro など
   - 実機: 接続したiOSデバイス

3. **ビルド＆実行**
   - `Cmd + R` でビルド＆実行
   - `Cmd + B` でビルドのみ

4. **Share Extensionのテスト**
   - 実機またはシミュレータでSafariやYouTubeアプリから共有

## デプロイ方法

### Cloud Functionsのデプロイ

```bash
# 全てのFunctionsをデプロイ
firebase deploy --only functions

# 特定の関数のみデプロイ
firebase deploy --only functions:processRecipeUrl
firebase deploy --only functions:healthCheck

# functionsディレクトリから実行する場合
cd functions
npm run deploy
```

### Firestore / Storage ルールのデプロイ

```bash
# Firestoreルールのみ
firebase deploy --only firestore:rules

# Firestoreインデックスのみ
firebase deploy --only firestore:indexes

# Storageルールのみ
firebase deploy --only storage

# 全てのルールを一括デプロイ
firebase deploy --only firestore,storage
```

### 全てをデプロイ

```bash
firebase deploy
```

## 注意事項

### 利用規約に関する注意

このアプリは各動画プラットフォーム（YouTube、TikTok、Instagram、Twitter/X）から動画をダウンロードする機能を含みます。

- **個人利用のみ**: ダウンロードした動画は個人的な利用に限定してください
- **著作権の尊重**: 動画の著作権は元の投稿者に帰属します。再配布や商用利用は禁止されています
- **利用規約の確認**: 各プラットフォームの利用規約を確認し、遵守してください
- **自己責任**: 本アプリの使用により発生した問題について、開発者は責任を負いません

### その他の注意点

- **APIキーの管理**: Claude APIキーは絶対にコードにハードコーディングしないでください
- **課金**: Claude APIおよびFirebaseは使用量に応じた課金が発生する場合があります
- **動画サイズ制限**: Cloud Storageのルールにより、100MB以下の動画ファイルのみ保存可能です
- **処理時間**: 動画のダウンロードとレシピ抽出には最大9分かかる場合があります

## ライセンス

このプロジェクトはプライベートプロジェクトです。
