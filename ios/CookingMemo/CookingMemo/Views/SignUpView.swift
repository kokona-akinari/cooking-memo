//
//  SignUpView.swift
//  CookingMemo
//
//  新規登録画面 - メールアドレスとパスワードでアカウントを作成
//

import SwiftUI

/// 新規登録画面
struct SignUpView: View {
    // 認証サービスのインスタンス（環境オブジェクトとして注入）
    @EnvironmentObject var authService: AuthService

    // ナビゲーション用
    @Environment(\.dismiss) private var dismiss

    // 入力フィールドの状態
    @State private var email = ""
    @State private var password = ""
    @State private var confirmPassword = ""

    // フォーカス管理
    @FocusState private var focusedField: Field?

    enum Field {
        case email
        case password
        case confirmPassword
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 32) {
                // ヘッダー
                headerView

                // 登録フォーム
                signUpFormView

                // バリデーションメッセージ
                validationMessages

                // 登録ボタン
                signUpButton

                // ログイン画面への遷移
                loginLink
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 40)
            .frame(maxWidth: .infinity)
            .background(Color.creamWhite)
        }
        .navigationTitle("新規登録")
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
        // ローディングオーバーレイ
        .overlay {
            if authService.isLoading {
                loadingOverlay
            }
        }
        // 登録成功時に画面を閉じる
        .onChange(of: authService.isAuthenticated) { _, isAuthenticated in
            if isAuthenticated {
                dismiss()
            }
        }
    }

    // MARK: - View Components

    /// ヘッダービュー
    private var headerView: some View {
        VStack(spacing: 16) {
            // 猫マスコット
            MascotView(type: .welcome, size: .medium, showMessage: false)

            // タイトル
            Text("アカウント作成")
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(.darkBrown)

            // 説明文
            Text("メールアドレスとパスワードを入力してアカウントを作成してください")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
    }

    /// 登録フォーム
    private var signUpFormView: some View {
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

                SecureField("6文字以上", text: $password)
                    .textContentType(.newPassword)
                    .focused($focusedField, equals: .password)
                    .submitLabel(.next)
                    .onSubmit {
                        focusedField = .confirmPassword
                    }
                    .chineseTextFieldStyle(isFocused: focusedField == .password)
            }

            // パスワード確認入力
            VStack(alignment: .leading, spacing: 8) {
                Text("パスワード（確認）")
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(.darkBrown)

                SecureField("もう一度入力", text: $confirmPassword)
                    .textContentType(.newPassword)
                    .focused($focusedField, equals: .confirmPassword)
                    .submitLabel(.done)
                    .onSubmit {
                        performSignUp()
                    }
                    .chineseTextFieldStyle(isFocused: focusedField == .confirmPassword)
            }
        }
    }

    /// バリデーションメッセージ
    @ViewBuilder
    private var validationMessages: some View {
        VStack(alignment: .leading, spacing: 4) {
            // パスワードの長さチェック
            if !password.isEmpty && password.count < 6 {
                ValidationMessageView(
                    message: "パスワードは6文字以上で入力してください",
                    isValid: false
                )
            }

            // パスワード一致チェック
            if !confirmPassword.isEmpty && password != confirmPassword {
                ValidationMessageView(
                    message: "パスワードが一致しません",
                    isValid: false
                )
            }

            // メールアドレス形式チェック
            if !email.isEmpty && !isValidEmail(email) {
                ValidationMessageView(
                    message: "正しいメールアドレスを入力してください",
                    isValid: false
                )
            }
        }
    }

    /// 登録ボタン
    private var signUpButton: some View {
        Button {
            performSignUp()
        } label: {
            Text("登録")
        }
        .buttonStyle(ChineseRedButtonStyle(isDisabled: !isFormValid))
        .disabled(!isFormValid)
    }

    /// ログイン画面へのリンク
    private var loginLink: some View {
        HStack {
            Text("既にアカウントをお持ちの方は")
                .foregroundColor(.secondary)

            Button {
                dismiss()
            } label: {
                Text("ログイン")
                    .fontWeight(.semibold)
                    .foregroundColor(.chineseRed)
            }
        }
        .font(.footnote)
    }

    /// ローディングオーバーレイ
    private var loadingOverlay: some View {
        ZStack {
            Color.black.opacity(0.4)
                .ignoresSafeArea()

            LoadingMascotView(message: "登録中...")
        }
    }

    // MARK: - Computed Properties

    /// フォームが有効かどうか
    private var isFormValid: Bool {
        !email.isEmpty &&
        !password.isEmpty &&
        !confirmPassword.isEmpty &&
        password.count >= 6 &&
        password == confirmPassword &&
        isValidEmail(email)
    }

    // MARK: - Methods

    /// メールアドレスの形式をチェック
    /// - Parameter email: チェックするメールアドレス
    /// - Returns: 有効な形式ならtrue
    private func isValidEmail(_ email: String) -> Bool {
        let emailRegex = #"^[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$"#
        let predicate = NSPredicate(format: "SELF MATCHES %@", emailRegex)
        return predicate.evaluate(with: email)
    }

    /// 新規登録処理を実行
    private func performSignUp() {
        guard isFormValid else { return }

        focusedField = nil
        Task {
            await authService.signUp(email: email, password: password)
        }
    }
}

/// バリデーションメッセージのビュー
struct ValidationMessageView: View {
    let message: String
    let isValid: Bool

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: isValid ? "checkmark.circle.fill" : "exclamationmark.circle.fill")
                .foregroundColor(isValid ? .chineseGold : .chineseRed)
                .font(.caption)

            Text(message)
                .font(.caption)
                .foregroundColor(isValid ? .chineseGold : .chineseRed)
        }
    }
}

#Preview {
    NavigationStack {
        SignUpView()
            .environmentObject(AuthService())
    }
}
