import SwiftUI
import UIKit

// MARK: - マスコットサイズ
enum MascotSize {
    case small   // 50pt - リスト内
    case medium  // 100pt - 空のリスト
    case large   // 150pt - ログイン画面

    var dimension: CGFloat {
        switch self {
        case .small: return 50
        case .medium: return 100
        case .large: return 150
        }
    }

    var fontSize: CGFloat {
        switch self {
        case .small: return 30
        case .medium: return 60
        case .large: return 90
        }
    }
}

// MARK: - マスコットタイプ
enum MascotType {
    case welcome     // お出迎え（ログイン画面）
    case empty       // 空のリスト
    case cooking     // 料理中（ローディング）
    case happy       // 成功時

    var systemImage: String {
        switch self {
        case .welcome: return "cat.fill"
        case .empty: return "cat"
        case .cooking: return "cat.fill"
        case .happy: return "cat.fill"
        }
    }

    var message: String? {
        switch self {
        case .welcome: return "いらっしゃいませ！"
        case .empty: return "レシピを追加してね"
        case .cooking: return "料理中..."
        case .happy: return nil
        }
    }
}

// MARK: - キラキラパーティクル
struct SparkleParticle: View {
    let delay: Double
    let size: CGFloat

    @State private var opacity: Double = 0
    @State private var scale: CGFloat = 0.5
    @State private var offsetY: CGFloat = 0
    @State private var rotation: Double = 0

    var body: some View {
        Image(systemName: "sparkle")
            .font(.system(size: size))
            .foregroundColor(.chineseGold)
            .opacity(opacity)
            .scaleEffect(scale)
            .rotationEffect(.degrees(rotation))
            .offset(y: offsetY)
            .onAppear {
                DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                    withAnimation(.easeOut(duration: 0.8).repeatForever(autoreverses: false)) {
                        opacity = 1
                        scale = 1.2
                        offsetY = -30
                        rotation = 180
                    }
                    withAnimation(.easeIn(duration: 0.8).repeatForever(autoreverses: false).delay(0.6)) {
                        opacity = 0
                    }
                }
            }
    }
}

// MARK: - マスコットビュー
struct MascotView: View {
    let type: MascotType
    let size: MascotSize
    var showMessage: Bool = true
    var isAnimating: Bool = false

    // アニメーション状態
    @State private var floatOffset: CGFloat = 0
    @State private var breatheScale: CGFloat = 1.0
    @State private var tiltAngle: Double = 0
    @State private var shadowRadius: CGFloat = 8
    @State private var shadowOffset: CGFloat = 4
    @State private var isAppeared: Bool = false
    @State private var cookingRotation: Double = 0
    @State private var showSparkles: Bool = false
    @State private var messageOpacity: Double = 0

    var body: some View {
        VStack(spacing: size == .small ? 4 : 16) {
            ZStack {
                // キラキラエフェクト（大きいサイズのみ）
                if size == .large && showSparkles {
                    sparkleEffects
                }

                // 影
                if size != .small {
                    Ellipse()
                        .fill(Color.black.opacity(0.15))
                        .frame(width: size.dimension * 0.6, height: size.dimension * 0.15)
                        .blur(radius: shadowRadius)
                        .offset(y: size.dimension * 0.5 + shadowOffset)
                }

                // マスコット本体
                mascotImage
                    .scaleEffect(breatheScale)
                    .offset(y: floatOffset)
                    .rotationEffect(.degrees(tiltAngle))
                    .scaleEffect(isAppeared ? 1.0 : 0.3)
                    .opacity(isAppeared ? 1.0 : 0)
            }

            // メッセージ
            if showMessage, let message = type.message {
                Text(message)
                    .font(size == .large ? .title3 : .caption)
                    .fontWeight(.bold)
                    .foregroundColor(.darkBrown)
                    .opacity(messageOpacity)
                    .scaleEffect(messageOpacity)
            }
        }
        .onAppear {
            // 登場アニメーション
            withAnimation(.spring(response: 0.6, dampingFraction: 0.6)) {
                isAppeared = true
            }

            // メッセージのフェードイン
            withAnimation(.easeOut(duration: 0.5).delay(0.3)) {
                messageOpacity = 1.0
            }

            if isAnimating {
                startAnimations()
            }
        }
        .onChange(of: isAnimating) { _, newValue in
            if newValue {
                startAnimations()
            }
        }
    }

    // キラキラエフェクト
    private var sparkleEffects: some View {
        ZStack {
            // 周囲に配置
            ForEach(0..<6, id: \.self) { index in
                SparkleParticle(
                    delay: Double(index) * 0.3,
                    size: CGFloat.random(in: 10...16)
                )
                .offset(
                    x: cos(Double(index) * .pi / 3) * (size.dimension * 0.7),
                    y: sin(Double(index) * .pi / 3) * (size.dimension * 0.5)
                )
            }
        }
    }

    // マスコット画像
    @ViewBuilder
    private var mascotImage: some View {
        if UIImage(named: "mascot_cat") != nil {
            Image("mascot_cat")
                .resizable()
                .scaledToFit()
                .frame(width: size.dimension, height: size.dimension)
                .rotationEffect(.degrees(type == .cooking ? cookingRotation : 0))
        } else {
            // SFSymbolでフォールバック
            Image(systemName: type.systemImage)
                .font(.system(size: size.fontSize))
                .foregroundStyle(
                    LinearGradient(
                        colors: [.chineseRed, .darkRed],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(width: size.dimension, height: size.dimension)
                .overlay(
                    Image(systemName: "sparkle")
                        .font(.system(size: size.fontSize * 0.25))
                        .foregroundColor(.chineseGold)
                        .offset(x: size.dimension * 0.3, y: -size.dimension * 0.3)
                )
        }
    }

    // アニメーション開始
    private func startAnimations() {
        // キラキラ表示
        showSparkles = true

        switch type {
        case .cooking:
            // 料理中: おたまを振るようなスイングアニメーション
            withAnimation(.easeInOut(duration: 0.3).repeatForever(autoreverses: true)) {
                cookingRotation = 15
            }
            // 上下の動き
            withAnimation(.easeInOut(duration: 0.4).repeatForever(autoreverses: true)) {
                floatOffset = -8
            }

        case .welcome:
            // ウェルカム: ふわふわ浮遊 + 呼吸 + 微揺れ
            withAnimation(.easeInOut(duration: 2.0).repeatForever(autoreverses: true)) {
                floatOffset = -12
                shadowOffset = 8
                shadowRadius = 12
            }
            withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true)) {
                breatheScale = 1.05
            }
            withAnimation(.easeInOut(duration: 3.0).repeatForever(autoreverses: true)) {
                tiltAngle = 3
            }

        case .empty:
            // 空リスト: ゆっくり浮遊 + 首かしげ
            withAnimation(.easeInOut(duration: 2.5).repeatForever(autoreverses: true)) {
                floatOffset = -8
                shadowOffset = 6
            }
            withAnimation(.easeInOut(duration: 4.0).repeatForever(autoreverses: true)) {
                tiltAngle = 8
            }

        case .happy:
            // ハッピー: 弾むアニメーション
            withAnimation(.interpolatingSpring(stiffness: 200, damping: 5).repeatForever(autoreverses: true)) {
                floatOffset = -15
            }
            withAnimation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true)) {
                breatheScale = 1.1
            }
        }
    }
}

// MARK: - 空のリスト用ビュー
struct EmptyListMascotView: View {
    var title: String = "まだレシピがありません"
    var subtitle: String = "お気に入りのレシピを追加しましょう"

    @State private var titleOffset: CGFloat = 20
    @State private var titleOpacity: Double = 0

    var body: some View {
        VStack(spacing: 24) {
            MascotView(type: .empty, size: .medium, isAnimating: true)

            VStack(spacing: 8) {
                Text(title)
                    .font(.title3)
                    .fontWeight(.bold)
                    .foregroundColor(.darkBrown)

                Text(subtitle)
                    .font(.subheadline)
                    .foregroundColor(.gray)
            }
            .offset(y: titleOffset)
            .opacity(titleOpacity)
        }
        .padding(40)
        .onAppear {
            withAnimation(.easeOut(duration: 0.6).delay(0.2)) {
                titleOffset = 0
                titleOpacity = 1
            }
        }
    }
}

// MARK: - ローディング用ビュー
struct LoadingMascotView: View {
    var message: String = "読み込み中..."

    @State private var dotCount: Int = 0
    @State private var cardScale: CGFloat = 0.8
    @State private var cardOpacity: Double = 0

    private let timer = Timer.publish(every: 0.5, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack(spacing: 20) {
            MascotView(type: .cooking, size: .medium, showMessage: false, isAnimating: true)

            HStack(spacing: 0) {
                Text(message.replacingOccurrences(of: "...", with: ""))
                    .font(.headline)
                    .foregroundColor(.darkBrown)

                Text(String(repeating: ".", count: dotCount))
                    .font(.headline)
                    .foregroundColor(.chineseRed)
                    .frame(width: 30, alignment: .leading)
            }
        }
        .padding(32)
        .background(
            RoundedRectangle(cornerRadius: 24)
                .fill(Color.white)
                .shadow(color: Color.chineseRed.opacity(0.2), radius: 20, x: 0, y: 10)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 24)
                .stroke(Color.chineseGold.opacity(0.3), lineWidth: 2)
        )
        .scaleEffect(cardScale)
        .opacity(cardOpacity)
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) {
                cardScale = 1.0
                cardOpacity = 1.0
            }
        }
        .onReceive(timer) { _ in
            dotCount = (dotCount + 1) % 4
        }
    }
}

// MARK: - 猫ちゃんのひとことアドバイス（カード型）
struct MascotTipView: View {
    let recipeCount: Int

    @State private var currentTipIndex: Int = 0
    @State private var catOffset: CGFloat = 0

    private let cookingTips = [
        "今日も料理頑張ってにゃ！",
        "野菜は大きめに切ると食感が楽しいにゃ",
        "調味料は少しずつ足すのがコツにゃ",
        "火加減は中火がおすすめにゃ！",
        "下ごしらえで味が決まるにゃ",
        "レシピ通りに作ってみてにゃ！",
        "今日は何を作るにゃ？",
        "お肉は常温に戻すと柔らかくなるにゃ",
        "塩は最後に調整するといいにゃ",
        "楽しく料理するのが一番にゃ！"
    ]

    private var dynamicMessage: String? {
        if recipeCount >= 10 {
            return "すごい！\(recipeCount)件もレシピがあるにゃ！"
        } else if recipeCount >= 5 {
            return "レシピが増えてきたにゃ〜"
        }
        return nil
    }

    private var displayTip: String {
        dynamicMessage ?? cookingTips[currentTipIndex % cookingTips.count]
    }

    var body: some View {
        // レシピカードと同じスタイルのカード
        HStack(spacing: 12) {
            // 猫ちゃん（カード内に配置）
            ZStack {
                // 背景の円（淡い赤）
                Circle()
                    .fill(Color.chineseRed.opacity(0.08))
                    .frame(width: 56, height: 56)

                tipMascotImage
                    .offset(y: catOffset)
            }

            // アドバイステキスト
            VStack(alignment: .leading, spacing: 4) {
                // ラベル
                Text("今日のひとこと")
                    .font(.caption2)
                    .fontWeight(.semibold)
                    .foregroundColor(.chineseRed)

                // メッセージ
                Text(displayTip)
                    .font(.subheadline)
                    .foregroundColor(.darkBrown)
                    .lineLimit(2)
            }

            Spacer()
        }
        .padding(10)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.chineseRed.opacity(0.15), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.05), radius: 3, x: 0, y: 1)
        .padding(.trailing, 14) // NavigationLinkの矢印分のスペース
        .onAppear {
            currentTipIndex = Int.random(in: 0..<cookingTips.count)

            // 猫ちゃんの控えめな揺れ
            withAnimation(
                .easeInOut(duration: 2.0)
                .repeatForever(autoreverses: true)
                .delay(0.5)
            ) {
                catOffset = -2
            }
        }
    }

    @ViewBuilder
    private var tipMascotImage: some View {
        if UIImage(named: "mascot_cat") != nil {
            Image("mascot_cat")
                .resizable()
                .scaledToFit()
                .frame(width: 44, height: 44)
        } else {
            Image(systemName: "cat.fill")
                .font(.system(size: 28))
                .foregroundColor(.chineseRed)
                .frame(width: 44, height: 44)
        }
    }
}

// MARK: - プレビュー
#Preview("マスコット一覧") {
    ScrollView {
        VStack(spacing: 40) {
            Group {
                Text("Large - Welcome")
                    .font(.caption)
                MascotView(type: .welcome, size: .large, isAnimating: true)
            }

            Divider()

            Group {
                Text("Medium - Empty")
                    .font(.caption)
                EmptyListMascotView()
            }

            Divider()

            Group {
                Text("Loading")
                    .font(.caption)
                LoadingMascotView()
            }

            Divider()

            Group {
                Text("Small")
                    .font(.caption)
                HStack {
                    MascotView(type: .happy, size: .small)
                    MascotView(type: .cooking, size: .small, isAnimating: true)
                }
            }
        }
        .padding()
    }
    .background(Color.creamWhite)
}
