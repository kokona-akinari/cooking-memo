//
//  LoginView.swift
//  CookingMemo
//
//  ログイン画面 - メール/パスワード、Google、Appleでのログイン
//

import SwiftUI
import AuthenticationServices

/// ログイン画面
struct LoginView: View {
    // 認証サービスのインスタンス（環境オブジェクトとして注入）
    @EnvironmentObject var authService: AuthService

    // 入力フィールドの状態
    @State private var email = ""
    @State private var password = ""

    // 新規登録画面の表示フラグ
    @State private var showSignUp = false

    // パスワードリセット関連
    @State private var showPasswordReset = false
    @State private var resetEmail = ""
    @State private var showResetConfirmation = false

    // フォーカス管理
    @FocusState private var focusedField: Field?

    enum Field {
        case email
        case password
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 32) {
                    // アプリロゴとタイトル
                    headerView

                    // ログインフォーム
                    loginFormView

                    // ログインボタン
                    loginButton

                    // パスワードを忘れた場合
                    forgotPasswordButton

                    // 区切り線
                    dividerView

                    // ソーシャルログインボタン
                    socialLoginButtons

                    // 新規登録への遷移
                    signUpLink
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 40)
                .frame(maxWidth: .infinity)
                .background(Color.creamWhite)
            }
            .navigationTitle("ログイン")
            .navigationBarTitleDisplayMode(.inline)
            .chineseNavigationStyle()
            // エラーアラート
            .alert("エラー", isPresented: .constant(authService.errorMessage != nil)) {
                Button("OK") {
                    authService.errorMessage = nil
                }
            } message: {
                if let errorMessage = authService.errorMessage {
                    Text(errorMessage)
                }
            }
            // パスワードリセットシート
            .sheet(isPresented: $showPasswordReset) {
                passwordResetSheet
            }
            // パスワードリセット完了アラート
            .alert("メールを送信しました", isPresented: $showResetConfirmation) {
                Button("OK") {}
            } message: {
                Text("パスワードリセット用のメールを送信しました。メールを確認してください。")
            }
            // 新規登録画面への遷移
            .navigationDestination(isPresented: $showSignUp) {
                SignUpView()
            }
            // ローディングオーバーレイ
            .overlay {
                if authService.isLoading {
                    loadingOverlay
                }
            }
        }
    }

    // MARK: - View Components

    /// ヘッダービュー（マスコットとタイトル）
    private var headerView: some View {
        VStack(spacing: 16) {
            // 猫マスコット
            MascotView(type: .welcome, size: .large, isAnimating: true)

            // アプリ名
            Text("CookingMemo")
                .font(.largeTitle)
                .fontWeight(.bold)
                .foregroundColor(.darkBrown)

            // サブタイトル
            Text("お気に入りのレシピを保存しよう")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
    }

    /// ログインフォーム
    private var loginFormView: some View {
        VStack(spacing: 16) {
            // メールアドレス入力
            VStack(alignment: .leading, spacing: 8) {
                Text("メールアドレス")
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(.darkBrown)

                TextField("example@email.com", text: $email)
                    .textContentType(.emailAddress)
                    .keyboardType(.emailAddress)
                    .autocapitalization(.none)
                    .focused($focusedField, equals: .email)
                    .submitLabel(.next)
                    .onSubmit {
                        focusedField = .password
                    }
                    .chineseTextFieldStyle(isFocused: focusedField == .email)
            }

            // パスワード入力
            VStack(alignment: .leading, spacing: 8) {
                Text("パスワード")
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(.darkBrown)

                SecureField("パスワード", text: $password)
                    .textContentType(.password)
                    .focused($focusedField, equals: .password)
                    .submitLabel(.done)
                    .onSubmit {
                        performLogin()
                    }
                    .chineseTextFieldStyle(isFocused: focusedField == .password)
            }
        }
    }

    /// ログインボタン
    private var loginButton: some View {
        Button {
            performLogin()
        } label: {
            Text("ログイン")
        }
        .buttonStyle(ChineseRedButtonStyle(isDisabled: !isFormValid))
        .disabled(!isFormValid)
    }

    /// パスワードを忘れた場合のボタン
    private var forgotPasswordButton: some View {
        Button {
            resetEmail = email
            showPasswordReset = true
        } label: {
            Text("パスワードをお忘れですか？")
                .font(.footnote)
                .foregroundColor(.chineseRed)
        }
    }

    /// 区切り線
    private var dividerView: some View {
        HStack {
            Rectangle()
                .fill(Color.chineseRed.opacity(0.3))
                .frame(height: 1)

            Text("または")
                .font(.caption)
                .foregroundColor(.secondary)

            Rectangle()
                .fill(Color.chineseRed.opacity(0.3))
                .frame(height: 1)
        }
    }

    /// ソーシャルログインボタン
    private var socialLoginButtons: some View {
        VStack(spacing: 12) {
            // Googleログインボタン
            Button {
                Task {
                    await authService.signInWithGoogle()
                }
            } label: {
                HStack {
                    Image("google_logo")
                        .resizable()
                        .frame(width: 20, height: 20)
                    Text("Googleでログイン")
                        .fontWeight(.medium)
                }
            }
            .buttonStyle(WhiteButtonStyle())

            // Apple Sign Inボタン
            SignInWithAppleButton(.signIn) { request in
                let appleRequest = authService.prepareAppleSignInRequest()
                request.requestedScopes = appleRequest.requestedScopes
                request.nonce = appleRequest.nonce
            } onCompletion: { result in
                switch result {
                case .success(let authorization):
                    Task {
                        await authService.handleAppleSignIn(authorization)
                    }
                case .failure(let error):
                    print("Apple Sign In failed: \(error.localizedDescription)")
                }
            }
            .signInWithAppleButtonStyle(.black)
            .frame(height: 50)
            .cornerRadius(12)
        }
    }

    /// 新規登録へのリンク
    private var signUpLink: some View {
        HStack {
            Text("アカウントをお持ちでない方は")
                .foregroundColor(.secondary)

            Button {
                showSignUp = true
            } label: {
                Text("新規登録")
                    .fontWeight(.semibold)
                    .foregroundColor(.chineseRed)
            }
        }
        .font(.footnote)
    }

    /// パスワードリセットシート
    private var passwordResetSheet: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Text("パスワードリセット用のメールアドレスを入力してください。")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)

                TextField("メールアドレス", text: $resetEmail)
                    .textFieldStyle(.roundedBorder)
                    .textContentType(.emailAddress)
                    .keyboardType(.emailAddress)
                    .autocapitalization(.none)

                Button {
                    Task {
                        await authService.sendPasswordResetEmail(email: resetEmail)
                        if authService.errorMessage == nil {
                            showPasswordReset = false
                            showResetConfirmation = true
                        }
                    }
                } label: {
                    Text("送信")
                        .fontWeight(.semibold)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                }
                .buttonStyle(.borderedProminent)
                .tint(.orange)
                .disabled(resetEmail.isEmpty)

                Spacer()
            }
            .padding(24)
            .navigationTitle("パスワードリセット")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("キャンセル") {
                        showPasswordReset = false
                    }
                }
            }
        }
        .presentationDetents([.medium])
    }

    /// ローディングオーバーレイ
    private var loadingOverlay: some View {
        ZStack {
            Color.black.opacity(0.4)
                .ignoresSafeArea()

            LoadingMascotView(message: "ログイン中...")
        }
    }

    // MARK: - Computed Properties

    /// フォームが有効かどうか
    private var isFormValid: Bool {
        !email.isEmpty && !password.isEmpty
    }

    // MARK: - Methods

    /// ログイン処理を実行
    private func performLogin() {
        focusedField = nil
        Task {
            await authService.signIn(email: email, password: password)
        }
    }
}

#Preview {
    LoginView()
        .environmentObject(AuthService())
}
