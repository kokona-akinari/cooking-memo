/**
 * Cooking Memo - Cloud Functions
 *
 * YouTube動画からレシピを抽出するためのCloud Functions
 */

import * as functions from "firebase-functions";
import * as admin from "firebase-admin";
import Anthropic from "@anthropic-ai/sdk";
import youtubeDl from "youtube-dl-exec";
import * as fs from "fs";
import * as path from "path";
import * as os from "os";

// Firebase Admin SDKの初期化
admin.initializeApp();

// Firestoreインスタンス
const db = admin.firestore();
// Cloud Storageインスタンス
const storage = admin.storage();

// ========================================
// 型定義
// ========================================

/**
 * 材料の型定義
 */
interface Ingredient {
  name: string;       // 材料名
  amount: string;     // 量（"2"、"適量" など）
  unit: string;       // 単位（"個"、"g"、"大さじ" など）
}

/**
 * 調理手順の型定義
 */
interface CookingStep {
  order: number;      // 手順番号（1から始まる）
  description: string; // 手順の説明
}

/**
 * Claude APIから返されるレシピデータの型定義
 */
interface ExtractedRecipe {
  ingredients: Ingredient[];   // 材料リスト
  steps: CookingStep[];        // 調理手順リスト
  cookingTime: string;         // 調理時間（"約30分" など）
  servings: string;            // 分量（"2人分" など）
}

/**
 * 動画メタデータの型定義
 */
interface VideoMetadata {
  title: string;           // 動画タイトル
  description: string;     // 動画説明文
  thumbnail: string;       // サムネイルURL
  duration: number;        // 動画の長さ（秒）
  uploader: string;        // 投稿者名
}

/**
 * processRecipeUrl関数のレスポンス型
 */
interface ProcessRecipeResponse {
  success: boolean;           // 処理成功フラグ
  recipeId?: string;          // 保存されたレシピのドキュメントID
  title?: string;             // レシピタイトル
  videoUrl?: string;          // Cloud StorageのダウンロードURL
  error?: string;             // エラーメッセージ
  errorCode?: string;         // エラーコード
}

// ========================================
// エラークラス定義
// ========================================

/**
 * カスタムエラークラス: URL無効エラー
 */
class InvalidUrlError extends Error {
  constructor(message: string) {
    super(message);
    this.name = "InvalidUrlError";
  }
}

/**
 * カスタムエラークラス: 動画取得失敗エラー
 */
class VideoFetchError extends Error {
  constructor(message: string) {
    super(message);
    this.name = "VideoFetchError";
  }
}

/**
 * カスタムエラークラス: AI抽出失敗エラー
 */
class AiExtractionError extends Error {
  constructor(message: string) {
    super(message);
    this.name = "AiExtractionError";
  }
}

// ========================================
// ヘルパー関数
// ========================================

/**
 * URLが有効な動画URLかどうかを検証する
 * 対応プラットフォーム: YouTube, TikTok, Instagram, Twitter/X
 *
 * @param url - 検証するURL
 * @returns 有効な場合はtrue
 */
function isValidVideoUrl(url: string): boolean {
  // 基本的なURL形式チェック
  try {
    new URL(url);
  } catch {
    return false;
  }

  // 対応プラットフォームのパターン
  const patterns = [
    /^https?:\/\/(www\.)?(youtube\.com|youtu\.be)\//,  // YouTube
    /^https?:\/\/(www\.)?tiktok\.com\//,               // TikTok
    /^https?:\/\/(www\.)?instagram\.com\//,            // Instagram
    /^https?:\/\/(www\.)?(twitter\.com|x\.com)\//,     // Twitter/X
  ];

  return patterns.some((pattern) => pattern.test(url));
}

/**
 * youtube-dl-execを使って動画のメタデータを取得する
 *
 * @param url - 動画URL
 * @returns 動画メタデータ
 * @throws VideoFetchError メタデータ取得に失敗した場合
 */
async function fetchVideoMetadata(url: string): Promise<VideoMetadata> {
  try {
    // youtube-dlでメタデータのみ取得（ダウンロードしない）
    // eslint-disable-next-line @typescript-eslint/no-explicit-any
    const output = await youtubeDl(url, {
      dumpSingleJson: true,    // JSON形式で出力
      skipDownload: true,      // ダウンロードしない
      noCheckCertificates: true,
      preferFreeFormats: true,
    } as any);

    // 型アサーションで必要なプロパティにアクセス
    const metadata = output as {
      title?: string;
      description?: string;
      thumbnail?: string;
      thumbnails?: Array<{url: string}>;
      duration?: number;
      uploader?: string;
      channel?: string;
    };

    return {
      title: metadata.title || "無題",
      description: metadata.description || "",
      thumbnail: metadata.thumbnail ||
        (metadata.thumbnails && metadata.thumbnails.length > 0
          ? metadata.thumbnails[0].url
          : ""),
      duration: metadata.duration || 0,
      uploader: metadata.uploader || metadata.channel || "不明",
    };
  } catch (error) {
    const errorMessage = error instanceof Error ? error.message : String(error);
    throw new VideoFetchError(`動画メタデータの取得に失敗しました: ${errorMessage}`);
  }
}

/**
 * youtube-dl-execを使って動画をダウンロードする
 *
 * @param url - 動画URL
 * @param outputPath - 保存先パス
 * @returns ダウンロードしたファイルのパス
 * @throws VideoFetchError ダウンロードに失敗した場合
 */
async function downloadVideo(url: string, outputPath: string): Promise<string> {
  try {
    // youtube-dlで動画をダウンロード
    await youtubeDl(url, {
      output: outputPath,
      format: "best[ext=mp4]/best",  // MP4形式を優先
      noCheckCertificates: true,
    });

    // ダウンロードされたファイルを確認
    if (!fs.existsSync(outputPath)) {
      throw new VideoFetchError("動画ファイルが見つかりません");
    }

    return outputPath;
  } catch (error) {
    if (error instanceof VideoFetchError) {
      throw error;
    }
    const errorMessage = error instanceof Error ? error.message : String(error);
    throw new VideoFetchError(`動画のダウンロードに失敗しました: ${errorMessage}`);
  }
}

/**
 * 動画ファイルをCloud Storageにアップロードする
 *
 * @param localFilePath - ローカルファイルパス
 * @param destinationPath - Cloud Storage上の保存先パス
 * @returns 公開URL
 */
async function uploadToStorage(
  localFilePath: string,
  destinationPath: string
): Promise<string> {
  const bucket = storage.bucket();

  // ファイルをアップロード
  await bucket.upload(localFilePath, {
    destination: destinationPath,
    metadata: {
      contentType: "video/mp4",
      metadata: {
        uploadedAt: new Date().toISOString(),
      },
    },
  });

  // 公開URLを生成（署名付きURL、7日間有効）
  const file = bucket.file(destinationPath);
  const [url] = await file.getSignedUrl({
    action: "read",
    expires: Date.now() + 7 * 24 * 60 * 60 * 1000, // 7日後
  });

  return url;
}

/**
 * Claude APIを使ってレシピを抽出する
 *
 * @param description - 動画の説明文
 * @param title - 動画タイトル
 * @returns 抽出されたレシピデータ
 * @throws AiExtractionError 抽出に失敗した場合
 */
async function extractRecipeWithClaude(
  description: string,
  title: string
): Promise<ExtractedRecipe> {
  // Claude APIキーを環境変数から取得
  const apiKey = process.env.ANTHROPIC_API_KEY ||
    functions.config().anthropic?.api_key;

  if (!apiKey) {
    throw new AiExtractionError("Claude APIキーが設定されていません");
  }

  // Anthropicクライアントを初期化
  const anthropic = new Anthropic({
    apiKey: apiKey,
  });

  // レシピ抽出用のプロンプト
  const prompt = `あなたは料理レシピの専門家です。以下の動画タイトルと説明文から、レシピ情報を抽出してJSON形式で出力してください。

## 動画タイトル
${title}

## 動画説明文
${description}

## 抽出ルール
1. 材料（ingredients）: 各材料について名前(name)、量(amount)、単位(unit)を抽出
   - 量が明記されていない場合は「適量」
   - 単位が不明な場合は空文字列
2. 調理手順（steps）: 順番(order)と説明(description)を抽出
   - 説明文から推測できる手順を論理的な順序で記載
3. 調理時間（cookingTime）: 推定調理時間を「約〇〇分」形式で
4. 分量（servings）: 何人分かを「〇人分」形式で（不明なら「2人分」）

## 出力形式
以下のJSON形式で出力してください。JSONのみを出力し、他の説明は不要です。

{
  "ingredients": [
    {"name": "材料名", "amount": "量", "unit": "単位"}
  ],
  "steps": [
    {"order": 1, "description": "手順の説明"}
  ],
  "cookingTime": "約30分",
  "servings": "2人分"
}`;

  try {
    // Claude APIを呼び出し
    const response = await anthropic.messages.create({
      model: "claude-sonnet-4-20250514",
      max_tokens: 2048,
      messages: [
        {
          role: "user",
          content: prompt,
        },
      ],
    });

    // レスポンスからテキストを取得
    const textContent = response.content.find((block) => block.type === "text");
    if (!textContent || textContent.type !== "text") {
      throw new AiExtractionError("Claude APIからの応答が空です");
    }

    const responseText = textContent.text;

    // JSONを抽出（コードブロック内の場合も対応）
    let jsonStr = responseText;
    const jsonMatch = responseText.match(/```json?\s*([\s\S]*?)\s*```/);
    if (jsonMatch) {
      jsonStr = jsonMatch[1];
    }

    // JSONをパース
    const recipe = JSON.parse(jsonStr.trim()) as ExtractedRecipe;

    // 基本的なバリデーション
    if (!recipe.ingredients || !Array.isArray(recipe.ingredients)) {
      recipe.ingredients = [];
    }
    if (!recipe.steps || !Array.isArray(recipe.steps)) {
      recipe.steps = [];
    }
    if (!recipe.cookingTime) {
      recipe.cookingTime = "不明";
    }
    if (!recipe.servings) {
      recipe.servings = "2人分";
    }

    return recipe;
  } catch (error) {
    if (error instanceof AiExtractionError) {
      throw error;
    }
    const errorMessage = error instanceof Error ? error.message : String(error);
    throw new AiExtractionError(`レシピの抽出に失敗しました: ${errorMessage}`);
  }
}

/**
 * レシピデータをFirestoreに保存する
 *
 * @param userId - ユーザーID
 * @param metadata - 動画メタデータ
 * @param recipe - 抽出されたレシピ
 * @param originalUrl - 元の動画URL
 * @param storageUrl - Cloud StorageのURL
 * @returns 保存されたドキュメントのID
 */
async function saveRecipeToFirestore(
  userId: string,
  metadata: VideoMetadata,
  recipe: ExtractedRecipe,
  originalUrl: string,
  storageUrl: string
): Promise<string> {
  // レシピドキュメントを作成
  const recipeDoc = {
    // 基本情報
    userId: userId,
    title: metadata.title,
    originalUrl: originalUrl,
    videoUrl: storageUrl,
    thumbnailUrl: metadata.thumbnail,

    // 動画メタデータ
    videoMetadata: {
      duration: metadata.duration,
      uploader: metadata.uploader,
      description: metadata.description,
    },

    // レシピ情報
    ingredients: recipe.ingredients,
    steps: recipe.steps,
    cookingTime: recipe.cookingTime,
    servings: recipe.servings,

    // メタデータ
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    status: "active",
  };

  // Firestoreに保存
  const docRef = await db.collection("recipes").add(recipeDoc);

  return docRef.id;
}

// ========================================
// Cloud Functions
// ========================================

/**
 * ヘルスチェック用のシンプルな関数
 * デプロイ確認に使用
 */
export const healthCheck = functions
  .region("asia-northeast1")
  .https.onRequest((request, response) => {
    response.json({
      status: "ok",
      timestamp: new Date().toISOString(),
      message: "Cooking Memo Functions is running",
    });
  });

/**
 * 動画URLからレシピを抽出・保存するメイン関数
 *
 * 処理フロー:
 * 1. URLバリデーション
 * 2. youtube-dl-execでメタデータ取得
 * 3. 動画をダウンロードしてCloud Storageにアップロード
 * 4. Claude APIで説明文からレシピを構造化抽出
 * 5. Firestoreにレシピデータを保存
 * 6. 結果を返す
 */
export const processRecipeUrl = functions
  .region("asia-northeast1")
  .runWith({
    timeoutSeconds: 540,  // 最大タイムアウト: 540秒（9分）
    memory: "1GB",        // メモリ: 1GB（動画処理に必要）
  })
  .https.onCall(async (data, context): Promise<ProcessRecipeResponse> => {
    // 認証チェック（ログインユーザーのみ実行可能）
    if (!context.auth) {
      return {
        success: false,
        error: "認証が必要です。ログインしてください。",
        errorCode: "UNAUTHENTICATED",
      };
    }

    const userId = context.auth.uid;
    const url = data?.url as string;

    // ========================================
    // Step 1: URLバリデーション
    // ========================================
    if (!url || typeof url !== "string") {
      return {
        success: false,
        error: "URLが指定されていません。",
        errorCode: "INVALID_URL",
      };
    }

    if (!isValidVideoUrl(url)) {
      return {
        success: false,
        error: "無効なURLです。YouTube、TikTok、Instagram、Twitterの動画URLを入力してください。",
        errorCode: "INVALID_URL",
      };
    }

    // 一時ファイルパスを準備
    const tempDir = os.tmpdir();
    const tempFileName = `video_${Date.now()}.mp4`;
    const tempFilePath = path.join(tempDir, tempFileName);

    try {
      // ========================================
      // Step 2: メタデータ取得
      // ========================================
      functions.logger.info(`メタデータ取得開始: ${url}`);
      const metadata = await fetchVideoMetadata(url);
      functions.logger.info(`メタデータ取得完了: ${metadata.title}`);

      // ========================================
      // Step 3: 動画ダウンロード & Cloud Storageアップロード
      // ========================================
      functions.logger.info("動画ダウンロード開始");
      await downloadVideo(url, tempFilePath);
      functions.logger.info("動画ダウンロード完了");

      // Cloud Storageにアップロード
      const storagePath = `videos/${userId}/${Date.now()}_${tempFileName}`;
      functions.logger.info("Cloud Storageアップロード開始");
      const storageUrl = await uploadToStorage(tempFilePath, storagePath);
      functions.logger.info("Cloud Storageアップロード完了");

      // ========================================
      // Step 4: Claude APIでレシピ抽出
      // ========================================
      functions.logger.info("レシピ抽出開始");
      const recipe = await extractRecipeWithClaude(
        metadata.description,
        metadata.title
      );
      functions.logger.info(`レシピ抽出完了: ${recipe.ingredients.length}個の材料`);

      // ========================================
      // Step 5: Firestoreに保存
      // ========================================
      functions.logger.info("Firestore保存開始");
      const recipeId = await saveRecipeToFirestore(
        userId,
        metadata,
        recipe,
        url,
        storageUrl
      );
      functions.logger.info(`Firestore保存完了: ${recipeId}`);

      // ========================================
      // Step 6: 成功レスポンス
      // ========================================
      return {
        success: true,
        recipeId: recipeId,
        title: metadata.title,
        videoUrl: storageUrl,
      };
    } catch (error) {
      // エラーハンドリング
      functions.logger.error("処理エラー:", error);

      if (error instanceof InvalidUrlError) {
        return {
          success: false,
          error: error.message,
          errorCode: "INVALID_URL",
        };
      }

      if (error instanceof VideoFetchError) {
        return {
          success: false,
          error: error.message,
          errorCode: "VIDEO_FETCH_ERROR",
        };
      }

      if (error instanceof AiExtractionError) {
        return {
          success: false,
          error: error.message,
          errorCode: "AI_EXTRACTION_ERROR",
        };
      }

      // 予期しないエラー
      const errorMessage = error instanceof Error ? error.message : "不明なエラー";
      return {
        success: false,
        error: `処理中にエラーが発生しました: ${errorMessage}`,
        errorCode: "UNKNOWN_ERROR",
      };
    } finally {
      // 一時ファイルのクリーンアップ
      try {
        if (fs.existsSync(tempFilePath)) {
          fs.unlinkSync(tempFilePath);
          functions.logger.info("一時ファイル削除完了");
        }
      } catch (cleanupError) {
        functions.logger.warn("一時ファイル削除エラー:", cleanupError);
      }
    }
  });
