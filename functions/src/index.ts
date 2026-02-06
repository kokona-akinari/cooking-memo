/**
 * Cooking Memo - Cloud Functions
 *
 * YouTube動画からレシピを抽出するためのCloud Functions
 * 注: Cloud Storageは使用せず、元の動画URLをそのまま保存（コスト0運用）
 */

import * as functions from "firebase-functions";
import * as admin from "firebase-admin";
import Anthropic from "@anthropic-ai/sdk";
import youtubeDl from "youtube-dl-exec";

// Firebase Admin SDKの初期化
admin.initializeApp();

// Firestoreインスタンス
const db = admin.firestore();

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
  videoUrl: string;        // 直接再生可能な動画URL（yt-dlpから取得）
}

/**
 * processRecipeUrl関数のレスポンス型
 */
interface ProcessRecipeResponse {
  success: boolean;           // 処理成功フラグ
  recipeId?: string;          // 保存されたレシピのドキュメントID
  title?: string;             // レシピタイトル
  sourceUrl?: string;         // 元の動画URL（TikTok/Instagram等）
  videoUrl?: string;          // 直接再生可能な動画URL
  thumbnailUrl?: string;      // サムネイルURL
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
 * youtube-dl-execを使って動画のメタデータと直接再生URLを取得する
 * 動画のダウンロードは行わず、メタデータのみを取得（コスト0運用）
 *
 * @param url - 動画URL
 * @returns 動画メタデータ（直接再生URL含む）
 * @throws VideoFetchError メタデータ取得に失敗した場合
 */
async function fetchVideoMetadata(url: string): Promise<VideoMetadata> {
  try {
    // youtube-dlでメタデータのみ取得（ダウンロードしない）
    // --dump-single-json で動画URLも含めた全情報を取得
    // eslint-disable-next-line @typescript-eslint/no-explicit-any
    const output = await youtubeDl(url, {
      dumpSingleJson: true,    // JSON形式で出力（動画URLも含む）
      noCheckCertificates: true,
      preferFreeFormats: true,
    } as any);

    // 型アサーションで必要なプロパティにアクセス
    const metadata = output as {
      title?: string;
      description?: string;
      thumbnail?: string;
      thumbnails?: Array<{url: string; preference?: number}>;
      duration?: number;
      uploader?: string;
      channel?: string;
      url?: string;           // 直接再生可能な動画URL
      webpage_url?: string;   // 元のページURL
    };

    // サムネイルURLを取得（最も高品質なものを選択）
    let thumbnailUrl = metadata.thumbnail || "";
    if (!thumbnailUrl && metadata.thumbnails && metadata.thumbnails.length > 0) {
      // preferenceが高いものを優先、なければ最後のもの（通常最高品質）
      const sortedThumbnails = [...metadata.thumbnails].sort(
        (a, b) => (b.preference || 0) - (a.preference || 0)
      );
      thumbnailUrl = sortedThumbnails[0].url;
    }

    return {
      title: metadata.title || "無題",
      description: metadata.description || "",
      thumbnail: thumbnailUrl,
      duration: metadata.duration || 0,
      uploader: metadata.uploader || metadata.channel || "不明",
      videoUrl: metadata.url || "",  // 直接再生可能なURL（期限付きの場合あり）
    };
  } catch (error) {
    const errorMessage = error instanceof Error ? error.message : String(error);
    throw new VideoFetchError(`動画メタデータの取得に失敗しました: ${errorMessage}`);
  }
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
 * Cloud Storageは使用せず、元URLと直接再生URLをそのまま保存
 *
 * @param userId - ユーザーID
 * @param metadata - 動画メタデータ
 * @param recipe - 抽出されたレシピ
 * @param sourceUrl - 元の動画URL（TikTok/Instagram等のページURL）
 * @returns 保存されたドキュメントのID
 */
async function saveRecipeToFirestore(
  userId: string,
  metadata: VideoMetadata,
  recipe: ExtractedRecipe,
  sourceUrl: string
): Promise<string> {
  // レシピドキュメントを作成
  const recipeDoc = {
    // 基本情報
    userId: userId,
    title: metadata.title,
    sourceUrl: sourceUrl,                    // 元のTikTok/Instagram URL
    videoUrl: metadata.videoUrl || "",       // yt-dlpで取得した直接再生URL（期限付きの場合あり）
    thumbnailUrl: metadata.thumbnail,        // サムネイルURL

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
 * Cloud Storageを使用せず、元の動画URLをそのまま保存（コスト0運用）
 *
 * 処理フロー:
 * 1. URLバリデーション
 * 2. yt-dlpでメタデータ取得（--dump-single-json）
 * 3. Claude APIで説明文からレシピを構造化抽出
 * 4. Firestoreにレシピデータを保存（元URL + 直接再生URL + サムネイル）
 * 5. 結果を返す
 */
export const processRecipeUrl = functions
  .region("asia-northeast1")
  .runWith({
    timeoutSeconds: 300,  // タイムアウト: 300秒（5分）- ダウンロード不要なので短縮
    memory: "512MB",      // メモリ: 512MB - ダウンロード不要なので削減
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

    try {
      // ========================================
      // Step 2: メタデータ取得（ダウンロードなし）
      // ========================================
      functions.logger.info(`メタデータ取得開始: ${url}`);
      const metadata = await fetchVideoMetadata(url);
      functions.logger.info(`メタデータ取得完了: ${metadata.title}`);
      functions.logger.info(`直接再生URL: ${metadata.videoUrl ? "取得成功" : "なし"}`);
      functions.logger.info(`サムネイルURL: ${metadata.thumbnail ? "取得成功" : "なし"}`);

      // ========================================
      // Step 3: Claude APIでレシピ抽出
      // ========================================
      functions.logger.info("レシピ抽出開始");
      const recipe = await extractRecipeWithClaude(
        metadata.description,
        metadata.title
      );
      functions.logger.info(`レシピ抽出完了: ${recipe.ingredients.length}個の材料`);

      // ========================================
      // Step 4: Firestoreに保存（元URL + 直接再生URL）
      // ========================================
      functions.logger.info("Firestore保存開始");
      const recipeId = await saveRecipeToFirestore(
        userId,
        metadata,
        recipe,
        url  // 元のTikTok/Instagram URL
      );
      functions.logger.info(`Firestore保存完了: ${recipeId}`);

      // ========================================
      // Step 5: 成功レスポンス
      // ========================================
      return {
        success: true,
        recipeId: recipeId,
        title: metadata.title,
        sourceUrl: url,                     // 元のURL
        videoUrl: metadata.videoUrl || "",  // 直接再生URL（期限付きの場合あり）
        thumbnailUrl: metadata.thumbnail,   // サムネイルURL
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
    }
  });
