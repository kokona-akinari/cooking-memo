//
//  AuthService.swift
//  CookingMemo
//
//  認証サービス - Firebase Authenticationとの連携を担当
//

import Foundation
import FirebaseAuth
import GoogleSignIn
import GoogleSignInSwift
import AuthenticationServices
import CryptoKit

/// 認証サービスクラス - Firebase Authのラッパー
@MainActor
class AuthService: ObservableObject {
    // MARK: - Published Properties

    /// 現在のユーザー
    @Published var currentUser: User?

    /// 認証済みかどうか
    @Published var isAuthenticated = false

    /// 読み込み中フラグ
    @Published var isLoading = false

    /// エラーメッセージ
    @Published var errorMessage: String?

    // MARK: - Private Properties

    /// Firebase Authのインスタンス
    private let auth = Auth.auth()

    /// 認証状態リスナーのハンドル
    private var authStateListener: AuthStateDidChangeListenerHandle?

    /// Apple Sign In用のnonce
    private var currentNonce: String?

    // MARK: - Singleton

    /// 共有インスタンス
    static let shared = AuthService()

    // MARK: - Initializer

    private init() {
        // 認証状態の変化を監視
        setupAuthStateListener()
    }

    deinit {
        // リスナーを削除
        if let listener = authStateListener {
            auth.removeStateDidChangeListener(listener)
        }
    }

    // MARK: - Private Methods

    /// 認証状態リスナーをセットアップ
    private func setupAuthStateListener() {
        authStateListener = auth.addStateDidChangeListener { [weak self] _, user in
            Task { @MainActor in
                self?.currentUser = user
                self?.isAuthenticated = user != nil
            }
        }
    }

    /// ランダムなnonceを生成（Apple Sign In用）
    private func randomNonceString(length: Int = 32) -> String {
        precondition(length > 0)
        var randomBytes = [UInt8](repeating: 0, count: length)
        let errorCode = SecRandomCopyBytes(kSecRandomDefault, randomBytes.count, &randomBytes)
        if errorCode != errSecSuccess {
            fatalError("Unable to generate nonce. SecRandomCopyBytes failed with OSStatus \(errorCode)")
        }

        let charset: [Character] = Array("0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._")
        let nonce = randomBytes.map { byte in
            charset[Int(byte) % charset.count]
        }
        return String(nonce)
    }

    /// nonceをSHA256でハッシュ化（Apple Sign In用）
    private func sha256(_ input: String) -> String {
        let inputData = Data(input.utf8)
        let hashedData = SHA256.hash(data: inputData)
        let hashString = hashedData.compactMap {
            String(format: "%02x", $0)
        }.joined()
        return hashString
    }

    // MARK: - Public Methods

    /// メールアドレスとパスワードでログイン
    /// - Parameters:
    ///   - email: メールアドレス
    ///   - password: パスワード
    func signIn(email: String, password: String) async {
        isLoading = true
        errorMessage = nil

        do {
            // Firebase Authでログイン
            let result = try await auth.signIn(withEmail: email, password: password)
            currentUser = result.user
            isAuthenticated = true
        } catch {
            // エラーメッセージを日本語に変換
            errorMessage = convertAuthError(error)
        }

        isLoading = false
    }

    /// メールアドレスとパスワードで新規登録
    /// - Parameters:
    ///   - email: メールアドレス
    ///   - password: パスワード
    func signUp(email: String, password: String) async {
        isLoading = true
        errorMessage = nil

        do {
            // Firebase Authで新規ユーザーを作成
            let result = try await auth.createUser(withEmail: email, password: password)
            currentUser = result.user
            isAuthenticated = true
        } catch {
            // エラーメッセージを日本語に変換
            errorMessage = convertAuthError(error)
        }

        isLoading = false
    }

    /// Googleアカウントでログイン
    func signInWithGoogle() async {
        isLoading = true
        errorMessage = nil

        // ルートビューコントローラーを取得
        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let rootViewController = windowScene.windows.first?.rootViewController else {
            errorMessage = "画面の取得に失敗しました"
            isLoading = false
            return
        }

        do {
            // Google Sign Inを実行
            let result = try await GIDSignIn.sharedInstance.signIn(withPresenting: rootViewController)

            // IDトークンを取得
            guard let idToken = result.user.idToken?.tokenString else {
                errorMessage = "Googleアカウントの認証に失敗しました"
                isLoading = false
                return
            }

            // Firebase認証用のクレデンシャルを作成
            let credential = GoogleAuthProvider.credential(
                withIDToken: idToken,
                accessToken: result.user.accessToken.tokenString
            )

            // Firebaseでログイン
            let authResult = try await auth.signIn(with: credential)
            currentUser = authResult.user
            isAuthenticated = true
        } catch {
            errorMessage = "Googleログインに失敗しました: \(error.localizedDescription)"
        }

        isLoading = false
    }

    /// Apple Sign Inのリクエストを準備
    /// - Returns: ASAuthorizationAppleIDRequest
    func prepareAppleSignInRequest() -> ASAuthorizationAppleIDRequest {
        let nonce = randomNonceString()
        currentNonce = nonce

        let appleIDProvider = ASAuthorizationAppleIDProvider()
        let request = appleIDProvider.createRequest()
        request.requestedScopes = [.fullName, .email]
        request.nonce = sha256(nonce)

        return request
    }

    /// Apple Sign Inの結果を処理
    /// - Parameter authorization: ASAuthorization
    func handleAppleSignIn(_ authorization: ASAuthorization) async {
        isLoading = true
        errorMessage = nil

        guard let appleIDCredential = authorization.credential as? ASAuthorizationAppleIDCredential,
              let appleIDToken = appleIDCredential.identityToken,
              let idTokenString = String(data: appleIDToken, encoding: .utf8),
              let nonce = currentNonce else {
            errorMessage = "Apple Sign Inの認証情報の取得に失敗しました"
            isLoading = false
            return
        }

        // Firebase認証用のクレデンシャルを作成
        let credential = OAuthProvider.appleCredential(
            withIDToken: idTokenString,
            rawNonce: nonce,
            fullName: appleIDCredential.fullName
        )

        do {
            // Firebaseでログイン
            let result = try await auth.signIn(with: credential)
            currentUser = result.user
            isAuthenticated = true
        } catch {
            errorMessage = "Apple Sign Inに失敗しました: \(error.localizedDescription)"
        }

        isLoading = false
    }

    /// ログアウト
    func signOut() {
        do {
            // Firebase Authからログアウト
            try auth.signOut()

            // Google Sign Inからもログアウト
            GIDSignIn.sharedInstance.signOut()

            currentUser = nil
            isAuthenticated = false
        } catch {
            errorMessage = "ログアウトに失敗しました: \(error.localizedDescription)"
        }
    }

    /// パスワードリセットメールを送信
    /// - Parameter email: メールアドレス
    func sendPasswordResetEmail(email: String) async {
        isLoading = true
        errorMessage = nil

        do {
            try await auth.sendPasswordReset(withEmail: email)
        } catch {
            errorMessage = convertAuthError(error)
        }

        isLoading = false
    }

    /// 認証エラーを日本語メッセージに変換
    /// - Parameter error: エラー
    /// - Returns: 日本語のエラーメッセージ
    private func convertAuthError(_ error: Error) -> String {
        let nsError = error as NSError

        // Firebase Auth エラーコードに基づいてメッセージを返す
        switch nsError.code {
        case AuthErrorCode.invalidEmail.rawValue:
            return "メールアドレスの形式が正しくありません"
        case AuthErrorCode.emailAlreadyInUse.rawValue:
            return "このメールアドレスは既に使用されています"
        case AuthErrorCode.weakPassword.rawValue:
            return "パスワードは6文字以上で入力してください"
        case AuthErrorCode.wrongPassword.rawValue:
            return "パスワードが間違っています"
        case AuthErrorCode.userNotFound.rawValue:
            return "このメールアドレスのユーザーが見つかりません"
        case AuthErrorCode.userDisabled.rawValue:
            return "このアカウントは無効化されています"
        case AuthErrorCode.networkError.rawValue:
            return "ネットワークエラーが発生しました"
        case AuthErrorCode.tooManyRequests.rawValue:
            return "リクエストが多すぎます。しばらく待ってから再試行してください"
        default:
            return "認証エラーが発生しました: \(error.localizedDescription)"
        }
    }
}
