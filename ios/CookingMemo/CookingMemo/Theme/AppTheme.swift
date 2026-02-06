import SwiftUI
import UIKit

// MARK: - カラーパレット
extension Color {
    // プライマリ（中華レッド）
    static let chineseRed = Color(hex: "E63946")

    // セカンダリ（ゴールド）
    static let chineseGold = Color(hex: "FFD700")

    // アクセント（ダークレッド）
    static let darkRed = Color(hex: "9B2335")

    // 背景（クリームホワイト）
    static let creamWhite = Color(hex: "FFF8F0")

    // テキスト（ダークブラウン）
    static let darkBrown = Color(hex: "3D2914")

    // Hex文字列からColorを生成
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

// MARK: - グラデーション
extension LinearGradient {
    // 赤のグラデーション（ボタン用）
    static let redGradient = LinearGradient(
        gradient: Gradient(colors: [Color.chineseRed, Color.darkRed]),
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    // 金のグラデーション（アクセント用）
    static let goldGradient = LinearGradient(
        gradient: Gradient(colors: [Color.chineseGold, Color(hex: "FFA500")]),
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}

// MARK: - ボタンスタイル
struct ChineseRedButtonStyle: ButtonStyle {
    var isDisabled: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .fontWeight(.semibold)
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(isDisabled ? AnyShapeStyle(Color.gray) : AnyShapeStyle(LinearGradient.redGradient))
            )
            .shadow(color: isDisabled ? .clear : Color.chineseRed.opacity(0.4), radius: 8, x: 0, y: 4)
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .animation(.easeInOut(duration: 0.2), value: configuration.isPressed)
    }
}

// 白背景ボタン（ソーシャルログイン用）
struct WhiteButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundColor(.darkBrown)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.white)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.chineseRed, lineWidth: 1.5)
                    )
            )
            .shadow(color: Color.black.opacity(0.05), radius: 4, x: 0, y: 2)
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .animation(.easeInOut(duration: 0.2), value: configuration.isPressed)
    }
}

// MARK: - テキストフィールドスタイル
struct ChineseTextFieldStyle: ViewModifier {
    var isFocused: Bool = false

    func body(content: Content) -> some View {
        content
            .padding()
            .background(Color.white)
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isFocused ? Color.chineseRed : Color.gray.opacity(0.3), lineWidth: isFocused ? 2 : 1)
            )
            .shadow(color: isFocused ? Color.chineseRed.opacity(0.2) : .clear, radius: 4, x: 0, y: 2)
    }
}

extension View {
    func chineseTextFieldStyle(isFocused: Bool = false) -> some View {
        self.modifier(ChineseTextFieldStyle(isFocused: isFocused))
    }
}

// MARK: - カードスタイル
struct ChineseCardStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(Color.white)
            .cornerRadius(16)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.chineseRed.opacity(0.2), lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(0.08), radius: 8, x: 0, y: 4)
    }
}

extension View {
    func chineseCardStyle() -> some View {
        self.modifier(ChineseCardStyle())
    }
}

// MARK: - タグスタイル
struct ChineseTagStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .font(.caption)
            .fontWeight(.medium)
            .foregroundColor(.white)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(
                Capsule()
                    .fill(Color.chineseRed)
            )
    }
}

extension View {
    func chineseTagStyle() -> some View {
        self.modifier(ChineseTagStyle())
    }
}

// MARK: - セクション区切り線
struct GoldDivider: View {
    var body: some View {
        HStack(spacing: 8) {
            Rectangle()
                .fill(LinearGradient.goldGradient)
                .frame(height: 2)

            Image(systemName: "star.fill")
                .font(.caption2)
                .foregroundColor(.chineseGold)

            Rectangle()
                .fill(LinearGradient.goldGradient)
                .frame(height: 2)
        }
        .padding(.vertical, 8)
    }
}

// MARK: - ナビゲーションバー設定
struct ChineseNavigationStyle: ViewModifier {
    func body(content: Content) -> some View {
        #if os(iOS)
        content
            .toolbarBackground(Color.chineseRed, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
        #else
        content
        #endif
    }
}

extension View {
    func chineseNavigationStyle() -> some View {
        self.modifier(ChineseNavigationStyle())
    }
}

// MARK: - アプリ全体のテーマ設定
struct AppTheme {
    static func configureAppearance() {
        #if os(iOS)
        // TabBarの外観設定
        let tabBarAppearance = UITabBarAppearance()
        tabBarAppearance.configureWithOpaqueBackground()
        tabBarAppearance.backgroundColor = UIColor.white

        // 選択時の色（金色）
        tabBarAppearance.stackedLayoutAppearance.selected.iconColor = UIColor(Color.chineseGold)
        tabBarAppearance.stackedLayoutAppearance.selected.titleTextAttributes = [.foregroundColor: UIColor(Color.chineseGold)]

        // 非選択時の色（赤）
        tabBarAppearance.stackedLayoutAppearance.normal.iconColor = UIColor(Color.chineseRed)
        tabBarAppearance.stackedLayoutAppearance.normal.titleTextAttributes = [.foregroundColor: UIColor(Color.chineseRed)]

        UITabBar.appearance().standardAppearance = tabBarAppearance
        UITabBar.appearance().scrollEdgeAppearance = tabBarAppearance

        // NavigationBarの外観設定
        let navBarAppearance = UINavigationBarAppearance()
        navBarAppearance.configureWithOpaqueBackground()
        navBarAppearance.backgroundColor = UIColor(Color.chineseRed)
        navBarAppearance.titleTextAttributes = [.foregroundColor: UIColor.white]
        navBarAppearance.largeTitleTextAttributes = [.foregroundColor: UIColor.white]

        UINavigationBar.appearance().standardAppearance = navBarAppearance
        UINavigationBar.appearance().compactAppearance = navBarAppearance
        UINavigationBar.appearance().scrollEdgeAppearance = navBarAppearance
        UINavigationBar.appearance().tintColor = .white
        #endif
    }
}
