//
//  ShareViewController.swift
//  CookingMemo Share Extension
//
//  Share Extension - 他アプリからURLを共有してレシピを追加
//

import UIKit
import Social
import UniformTypeIdentifiers

/// Share Extension用のViewController
class ShareViewController: UIViewController {

    // MARK: - UI Components

    /// タイトル入力フィールド
    private let titleTextField: UITextField = {
        let textField = UITextField()
        textField.placeholder = "レシピ名を入力"
        textField.borderStyle = .roundedRect
        textField.translatesAutoresizingMaskIntoConstraints = false
        return textField
    }()

    /// URL表示ラベル
    private let urlLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 14)
        label.textColor = .secondaryLabel
        label.numberOfLines = 2
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    /// 保存ボタン
    private let saveButton: UIButton = {
        let button = UIButton(type: .system)
        button.setTitle("保存", for: .normal)
        button.titleLabel?.font = .boldSystemFont(ofSize: 16)
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()

    /// キャンセルボタン
    private let cancelButton: UIButton = {
        let button = UIButton(type: .system)
        button.setTitle("キャンセル", for: .normal)
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()

    // MARK: - Properties

    /// 共有されたURL
    private var sharedURL: String?

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        extractSharedContent()
    }

    // MARK: - Setup

    /// UI要素を配置
    private func setupUI() {
        view.backgroundColor = .systemBackground

        // コンテナビュー
        let containerView = UIView()
        containerView.backgroundColor = .secondarySystemBackground
        containerView.layer.cornerRadius = 12
        containerView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(containerView)

        // タイトルラベル
        let titleLabel = UILabel()
        titleLabel.text = "レシピを保存"
        titleLabel.font = .boldSystemFont(ofSize: 18)
        titleLabel.translatesAutoresizingMaskIntoConstraints = false

        containerView.addSubview(titleLabel)
        containerView.addSubview(titleTextField)
        containerView.addSubview(urlLabel)
        containerView.addSubview(saveButton)
        containerView.addSubview(cancelButton)

        // ボタンのアクション設定
        saveButton.addTarget(self, action: #selector(saveButtonTapped), for: .touchUpInside)
        cancelButton.addTarget(self, action: #selector(cancelButtonTapped), for: .touchUpInside)

        // Auto Layout制約
        NSLayoutConstraint.activate([
            containerView.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            containerView.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            containerView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            containerView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),

            titleLabel.topAnchor.constraint(equalTo: containerView.topAnchor, constant: 20),
            titleLabel.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 16),

            titleTextField.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 16),
            titleTextField.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 16),
            titleTextField.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -16),

            urlLabel.topAnchor.constraint(equalTo: titleTextField.bottomAnchor, constant: 12),
            urlLabel.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 16),
            urlLabel.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -16),

            saveButton.topAnchor.constraint(equalTo: urlLabel.bottomAnchor, constant: 20),
            saveButton.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -16),
            saveButton.bottomAnchor.constraint(equalTo: containerView.bottomAnchor, constant: -20),

            cancelButton.centerYAnchor.constraint(equalTo: saveButton.centerYAnchor),
            cancelButton.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 16)
        ])
    }

    /// 共有されたコンテンツを抽出
    private func extractSharedContent() {
        guard let extensionItem = extensionContext?.inputItems.first as? NSExtensionItem,
              let attachments = extensionItem.attachments else {
            return
        }

        // URLを探す
        for attachment in attachments {
            if attachment.hasItemConformingToTypeIdentifier(UTType.url.identifier) {
                attachment.loadItem(forTypeIdentifier: UTType.url.identifier, options: nil) { [weak self] (data, error) in
                    DispatchQueue.main.async {
                        if let url = data as? URL {
                            self?.sharedURL = url.absoluteString
                            self?.urlLabel.text = url.absoluteString

                            // URLからタイトルを推測（ホスト名を使用）
                            if let host = url.host {
                                self?.titleTextField.text = "\(host)のレシピ"
                            }
                        }
                    }
                }
                return
            }

            // テキストとしてURLが共有された場合
            if attachment.hasItemConformingToTypeIdentifier(UTType.plainText.identifier) {
                attachment.loadItem(forTypeIdentifier: UTType.plainText.identifier, options: nil) { [weak self] (data, error) in
                    DispatchQueue.main.async {
                        if let text = data as? String,
                           let url = URL(string: text),
                           url.scheme?.hasPrefix("http") == true {
                            self?.sharedURL = text
                            self?.urlLabel.text = text
                        }
                    }
                }
            }
        }
    }

    // MARK: - Actions

    /// 保存ボタンタップ
    @objc private func saveButtonTapped() {
        guard let url = sharedURL,
              let title = titleTextField.text, !title.isEmpty else {
            // タイトルが空の場合はアラート表示
            let alert = UIAlertController(
                title: "エラー",
                message: "レシピ名を入力してください",
                preferredStyle: .alert
            )
            alert.addAction(UIAlertAction(title: "OK", style: .default))
            present(alert, animated: true)
            return
        }

        // App Group経由でメインアプリにデータを渡す
        saveToAppGroup(url: url, title: title)

        // Extension終了
        extensionContext?.completeRequest(returningItems: nil, completionHandler: nil)
    }

    /// キャンセルボタンタップ
    @objc private func cancelButtonTapped() {
        extensionContext?.cancelRequest(withError: NSError(
            domain: "com.example.cookingmemo.share",
            code: 0,
            userInfo: [NSLocalizedDescriptionKey: "ユーザーがキャンセルしました"]
        ))
    }

    /// App Groupにデータを保存
    private func saveToAppGroup(url: String, title: String) {
        // App Group経由でデータを共有
        let sharedDefaults = UserDefaults(suiteName: "group.com.example.cookingmemo")

        let recipeData: [String: Any] = [
            "url": url,
            "title": title,
            "timestamp": Date().timeIntervalSince1970
        ]

        // 保留中のレシピとして保存（メインアプリ起動時に処理）
        sharedDefaults?.set(recipeData, forKey: "pendingRecipe")
        sharedDefaults?.synchronize()
    }
}
