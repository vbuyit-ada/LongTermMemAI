# LongTermMemAI (本地長期記憶 AI)

![Platform](https://img.shields.io/badge/Platform-localhost-0078D6)
![Node.js](https://img.shields.io/badge/Node.js-Express-339933?logo=node.js&logoColor=white)
![Vector DB](https://img.shields.io/badge/Vector%20DB-ChromaDB-00A98F)
![LLM](https://img.shields.io/badge/LLM-Local-success)
![Privacy](https://img.shields.io/badge/Privacy-100%25%20Local-success)
![License](https://img.shields.io/github/license/vbuyit-ada/LongTermMemAI)

A **local long-term memory chat app**: Node/Express, a local LLM, ChromaDB vector memory and local embeddings. It recalls relevant memories before generating, then reflects on the user's input in the background to extract new memories — with deduplication so the memory store does not fill with repeats.

一個**本地長期記憶聊天程式**：Node/Express、本地 LLM、ChromaDB 向量記憶同本地 embeddings。回答前先 recall 相關記憶，之後喺背景 reflect 用戶輸入、提取新記憶，並以 dedup 防止重複記憶污染。

> ⚠️ Local use only: there is no authentication. Do not expose it to the public internet.
> 只限本地使用：程式冇登入驗證，唔好公開到互聯網。

---

## ✨ 核心特色 (Key Features)

* **Recall → Generate → Reflect**：先檢索長期記憶，再生成回答，最後背景提取新記憶。
* **防記憶污染**：reflect 只讀 user input，絕不讀 AI 自己嘅回覆；新記憶入庫前經 dedup 過濾。
* **100% 本地**：LLM、embeddings、ChromaDB 全部本地運行，私隱唔出機。
* **API**：`/api/chat`、`/api/memories`，方便其他本地程式接入。

## 🔄 系統架構與運作流程 (Architecture & Workflow)

```mermaid
flowchart TD
    A["🧑 用戶輸入"] --> B["Recall<br/>ChromaDB 向量檢索相關記憶"]
    B --> C["Generate<br/>本地 LLM 結合記憶生成回答"]
    C --> D["回覆用戶"]
    A --> E["Reflect (背景)<br/>只讀 user input 提取新記憶"]
    E --> F{"Dedup<br/>同已有記憶重複？"}
    F -- 重複 --> G["唔入庫"]
    F -- 新記憶 --> H["寫入 ChromaDB"]
    H --> B

    style A fill:#e1f5fe,stroke:#0288d1
    style C fill:#e8f5e9,stroke:#388e3c
    style E fill:#fff3e0,stroke:#f57c00
    style H fill:#f3e5f5,stroke:#7b1fa2
```

![LongTermMemAI Console Preview](./2026-10-11_20h23_43.png)

## 🚀 快速開始

1. 取得最新程式碼：

   首次使用時，複製專案並進入資料夾：

   ```sh
   git clone https://github.com/vbuyit-ada/LongTermMemAI.git
   cd LongTermMemAI
   ```

   已有專案副本時，先進入專案資料夾，再更新程式碼：

   ```sh
   cd LongTermMemAI
   git pull
   ```

2. 依照下方「安裝與設定本機服務」安裝 Node.js、WSL2 Debian 原生 Docker 和 LocModel，並啟動 LocModel。
3. 參考下方[設定](#設定)建立 `.env` 檔案，並確認 LocModel 和 ChromaDB 的網址與服務設定相符。
4. 在 Windows 專案目錄執行 `install.bat`（僅在 Windows 可直接呼叫到相容的 `docker.exe` 時可用）。此腳本會檢查 Windows PATH 中的 Node.js、Docker 和 LocModel，啟動或建立舊版名稱為 `chromadb` 的 ChromaDB 容器、安裝 npm 相依套件，然後啟動應用程式。WSL2 Debian 原生 Docker 環境不一定能由此腳本呼叫；可改用下方手動方式：

   ```sh
   npm install
   node server.js
   ```

5. 在瀏覽器開啟 [http://localhost:3300](http://localhost:3300)。本應用程式沒有登入驗證，請只在本機使用，勿將伺服器公開至網際網路。

`install.bat` 不會安裝 Node.js、WSL2 Docker 或 LocModel，也不會下載大型 GGUF 模型；請先依照下方指引安裝並設定這些項目。此批次檔預設呼叫 Windows 的 `docker.exe`，不會自動執行 `wsl.exe`；若 Docker daemon 只在 Debian WSL 中執行，請先手動啟動容器並執行 `npm install`、`node server.js`。若 `.env` 不存在，腳本會從 `.env.example` 建立；已有 `.env` 時不會覆寫。

## 🛠️ 近期重大架構優化進展 (Recent Progress)

為了從雲端免費 API 遷移至**本地離線小參數模型（4B GGUF）**，並徹底解決推理延遲、記憶幻覺、跨類別重複及多語言錯亂問題，專案完成了以下核心底層升級：

1. **本地端 LocModel (Vulkan GPU) 離線引擎整合與推理加速**
   - 將推論核心從雲端 OpenRouter 遷移至本機 **LocModel（`llama-server` + Vulkan GPU 加速）**，搭配 `DeepSeek-V4-Pro-Qwen3.5-4B`（`Q4_K_M`）實現零網路、零 API 費用、完全私密的本地運行。
   - 在 `server.js` 的對話與背景反思請求中顯式注入 `chat_template_kwargs: { enable_thinking: false }` 與 `max_tokens` 上限，並自動剝離任何殘留的 `<think>...</think>` 推理標籤，將本地 4B 模型的單輪對話時間從超過 130 秒大幅縮短至 **6–10 秒**。
   - ChromaDB 可在 Debian WSL2 中以原生 Docker 啟動；不再需要常駐 Docker Desktop，因此可在需要時啟動容器、完成工作後停止，以節省系統記憶體。

2. **純淨用戶事實抽取與跨類別排重防線 (Anti-Hallucination & Cross-Category Deduplication)**
   - **隔離 AI 腦補迴圈**：修正原本將 `AI` 回覆一併送入背景反思導致 4B 模型誤將 AI 的玩笑或延伸聯想存成用戶事實的問題。`triggerAsyncReflection` 現僅根據 `userMsg` 抽取用戶親口陳述的新事實。
   - **明確分類路由規則**：在 `METACOGNITION_PROMPT` 中加入明確定義與範例，強制所有個人偏好、喜好與「最愛事物（favorite X）」統一歸入 `[Observations]`，避免誤存入 `[World Facts]`。
   - **跨類別雙層排重檢查**：寫入前合併檢索 `WFX`、`Experiences` 與 `Observations` 三大類別的既有記憶，忽略大小寫、標點及空白後，略過正規化文字相同或字元 bigram Dice 相似度至少 `0.90` 的條目，防止同一事實重複寫入不同集合。

3. **ChromaDB 集合 UUID 記憶體快取與量化 Embedding 最佳化 (`memory-engine.js`)**
   - 在 `getCollectionIdViaAPI` 中引入 `collectionIdCache`，將 `WFX`、`Experiences`、`Observations` 的集合 UUID 快取於記憶體中，消除每輪對話高達 12 次的重複資料庫檢查與查詢 HTTP 請求。
   - 顯式啟用 `@xenova/transformers` 的 `{ quantized: true }` 量化模式並以單例 Promise 鎖定載入流程，降低 Node.js 常駐記憶體佔用並避免並發初始化競爭。

4. **配額監控、人稱身份錨定與動態語言鏡像 (Telemetry, Identity Anchoring & Language Mirroring)**
   - 引入本地自動化追蹤文件 `telemetry.log`，精準記錄每次對話（`CHAT`）與記憶反思（`REFLECTION`）消耗的 Tokens，並保留備援模型熔斷保護。
   - **身份錨定與時序脈絡**：強制 AI 將記憶主體統一規範為 `User` 與 `AI`，並在檢索結果附上 `UTC` 時間戳提示模型優先參考較新記憶。
   - **動態語言鏡像感知**：在系統提示詞中植入語言鏡像原則，使模型能依據用戶當下提問的語言（繁體中文或英文）精準切換回覆語言。

聊天提示中的記憶文字壓縮由 `server.js` 的 `MEMORY_CONFIG` 控制。預設 `COMPRESSION_ENABLED` 為 `false`；設為 `true` 時，僅將提供給聊天模型的每筆檢索記憶截斷至 `MAX_CHAR_LENGTH`（目前為 150 個 UTF-16 code units），不會改寫 ChromaDB 中儲存的原文。

## 專案檔案

```text
LongTermMemAI/
├── .gitignore
├── README.md
├── .env.example                 # 本機設定範本
├── LICENSE
├── install.bat                  # Windows docker.exe 安裝及啟動輔助腳本（不會自動呼叫 WSL Docker）
├── uninstall.bat                # Windows docker.exe 移除輔助腳本（不會自動呼叫 WSL Docker）
├── memory-engine.js             # 本機量化 embedding 與 ChromaDB 記憶快取操作
├── memory-deduplication.js      # 記憶文字近似排重
├── package.json                 # 專案依賴
├── package-lock.json
├── server.js                    # Express 伺服器、LocModel/OpenRouter 串接與記憶管理 API
├── test-api.js                  # 探測遠端模型清單並更新備援模型設定（雲端模式用）
├── test-chroma-api.js           # 測試 ChromaDB heartbeat
├── test-hf.js                   # 測試本機 Transformers.js embedding
├── test-memory-deduplication.js # 測試記憶近似排重
└── public/
    ├── index.html               # 聊天介面（含回覆耗時計時器）
    ├── crystal.html             # 記憶管理主控台
    └── crystal.js               # 主控台的記憶載入與管理操作
```

`.env` 是本機設定檔，請依下方說明自行建立；它和 `node_modules/` 均已列入 `.gitignore`，不會提交至 Git。`.env.example` 是安全的設定範本；若 `.env` 不存在，`install.bat` 會複製此範本建立。

## 需求

- Node.js 18 或更新版本（需支援內建 `fetch`）。
- 本機運行中的 **LocModel**（`llama-server` 本地端點，預設 `http://127.0.0.1:8686/v1`，建議啟用 Vulkan GPU 加速；亦可切換回 OpenRouter 雲端 API）。
- 可連線的本機 **ChromaDB v2** 服務（例如透過 WSL2 Debian 原生 Docker 以 host network 運行於 `http://localhost:8000`）。
- 首次使用 embedding 時可下載 `Xenova/all-MiniLM-L6-v2` 量化模型檔案（之後可完全離線運行）。
- 瀏覽器需能載入聊天頁面使用的前端資源。

## 安裝與設定本機服務

以下步驟以 Windows 為例。LocModel 和 ChromaDB 都必須先啟動，LongTermMemAI 才能正常聊天及存取記憶。

### 安裝 Node.js

1. 到 [Node.js 官方下載頁](https://nodejs.org/en/download)下載並安裝 Windows LTS 版本。安裝程式會一併安裝 `npm`。
2. 安裝完成後重新開啟 PowerShell，確認版本：

   ```powershell
   node --version
   npm --version
   ```

本專案需要 Node.js 18 或更新版本。

### 安裝及啟動 LocModel

1. 從 [llama.cpp Releases](https://github.com/ggml-org/llama.cpp/releases)下載 Windows x64 Vulkan 版本並解壓縮。若沒有可用的 Vulkan GPU，請改用 Windows x64 CPU 版本。
2. 下載相容的 GGUF 模型檔案，放到固定位置，例如 `C:\AI-Models\your-model.gguf`。本專案目前使用 [DeepSeek-V4-Pro-Qwen3.5-4B-UNCENSORED-heretic GGUF](https://huggingface.co/mradermacher/DeepSeek-V4-Pro-Qwen3.5-4B-UNCENSORED-heretic-GGUF) 的 `Q4_K_M` 檔案（約 2.8 GB）；下載前請確認模型檔案來源及授權。
3. 在 PowerShell 切換到解壓縮後含有 `llama-server.exe` 的資料夾，啟動伺服器（將模型路徑改成實際位置）：

   ```powershell
   .\llama-server.exe -m "C:\AI-Models\your-model.gguf" --host 127.0.0.1 --port 8686 -ngl 99
   ```

   `-ngl 99` 會嘗試將模型層卸載到 GPU；若使用 CPU 版本，請移除這個參數。保持此 PowerShell 視窗開啟。
4. 開啟另一個 PowerShell，確認 API 有回應：

   ```powershell
   curl.exe http://127.0.0.1:8686/v1/models
   ```

   `.env` 的 `OPENROUTER_BASE_URL` 預設為 `http://127.0.0.1:8686/v1`。`ACTIVE_CHAT_MODEL` 請填入所用模型的名稱；如模型伺服器回傳的 ID 不同，請以 `/v1/models` 回傳值為準。

### 安裝及啟動 ChromaDB (WSL 原生 Docker Engine)

1. 確認 WSL2（如 Debian）已安裝原生 Docker Engine 並啟動服務（已移除 Docker Desktop 以節省記憶體）。
2. 在 WSL 終端機建立並啟動 ChromaDB 容器，將資料掛載於 `~/chroma_data` 並使用 `--network host` 讓 Windows 端可直接連線：
   ```bash
   docker run -d \
     --name longtermmem-chromadb \
     --network host \
     -v ~/chroma_data:/data \
     chromadb/chroma:latest
   ```
   *(平時不使用時可用 `docker stop longtermmem-chromadb` 釋放記憶體，需要時再執行 `docker start longtermmem-chromadb`。)*
3. 在 Windows PowerShell 確認 ChromaDB heartbeat 有回應：
   ```powershell
   curl.exe http://localhost:8000/api/v2/heartbeat
   ```

   `.env` 的 `CHROMA_BASE_URL` 預設為 `http://localhost:8000/api/v2`。若 `longtermmem-chromadb` 容器名稱已存在，請先用 `docker start longtermmem-chromadb`；若 8000 連接埠已被其他服務使用，請先停止該服務或調整 ChromaDB 的 host network 設定及 `CHROMA_BASE_URL`。
   標準 ChromaDB 安裝的 tenant 名稱是 `default_tenant`，請將 `.env` 的 `CHROMA_TENANT_UUID` 設為 `default_tenant`。若使用自行建立的 tenant，請改填該 tenant 的實際名稱。

## 設定

在本機建立 `.env` 並設定下列變數（預設已改為指向本機 **LocModel** 端點）。不要將實際金鑰或其他機密提交至 Git。

| 變數 | 建議設定值（本機 LocModel 模式） | 用途 |
| --- | --- | --- |
| `OPENROUTER_BASE_URL` | `http://127.0.0.1:8686/v1` | 本機 LocModel 的 OpenAI 相容 API base URL（若切回雲端則設為 `https://openrouter.ai/api/v1`）。 |
| `OPENROUTER_API_KEY` | `local-locmodel-key` | 本機 LocModel 可填任意非空字串以通過啟動檢查（雲端模式則填 OpenRouter API 金鑰）。 |
| `ACTIVE_CHAT_MODEL` | `DeepSeek-V4-Pro-Qwen3.5-4B-UNCENSORED-heretic` | 本機 LocModel 載入的模型名稱；未設定時程式預設為 `openrouter/free`。 |
| `FALLBACK_MODEL_POOL` | *(留空)* | 逗號分隔的備援模型 ID；本機單模型運行時請留空。 |
| `CHROMA_BASE_URL` | `http://localhost:8000/api/v2` | ChromaDB API base URL，須包含 `/api/v2`。 |
| `CHROMA_COLLECTIONS_PATH` | `/tenants/default/databases/default/collections` | ChromaDB 集合資源路徑。 |
| `CHROMA_TENANT_UUID` | `default_tenant` | ChromaDB tenant 名稱；標準安裝使用 `default_tenant`，自訂 tenant 請填實際名稱。 |
| `CHROMA_COLLECTION_PREFIX` | `LongTermMemAI_or_` | 集合名稱前綴；未設定時使用 `LongTermMemAI_or_`。 |
| `APP_URL` | `http://localhost` | 應用程式主機網址，不含連接埠。 |
| `PORT` | `3300` | Express 伺服器監聽的連接埠。 |

`OPENROUTER_BASE_URL` 和 `CHROMA_BASE_URL` 已包含 API 版本路徑；程式會再分別附加 `/chat/completions` 或 ChromaDB 資源路徑。設定時不要省略或重複版本路徑。

### `.env` 範例（本機 LocModel 配置）

```env
# For Local LocModel (llama-server)
OPENROUTER_BASE_URL=http://127.0.0.1:8686/v1
OPENROUTER_API_KEY=local-locmodel-key
ACTIVE_CHAT_MODEL=DeepSeek-V4-Pro-Qwen3.5-4B-UNCENSORED-heretic
FALLBACK_MODEL_POOL=

# --- For OpenRouter cloud AI ---
#OPENROUTER_BASE_URL=https://openrouter.ai
#OPENROUTER_API_KEY=<Your Openrouter API Key>>
#ACTIVE_CHAT_MODEL=openrouter/free
#FALLBACK_MODEL_POOL=liquid/lfm-2.5-2.6b:free,nvidia/nemotron-3.5-lightning:free,nvidia/nemotron-3-ultra-550b-a55b:free

# For ChromaDB v2 (Docker)
CHROMA_BASE_URL=http://localhost:8000/api/v2
CHROMA_COLLECTIONS_PATH=/tenants/default/databases/default/collections
CHROMA_TENANT_UUID=default_tenant
CHROMA_COLLECTION_PREFIX=LongTermMemAI_or_

# For App
APP_URL=http://localhost
PORT=3300
```

> ⚠️ **注意**：使用本機 **LocModel** 模式時，請勿執行 `node test-api.js`，否則該腳本會嘗試連線 OpenRouter 並覆寫 `.env` 中的 `ACTIVE_CHAT_MODEL` 與 `FALLBACK_MODEL_POOL`。

## 聊天與記憶流程

1. **Phase 1 — 記憶檢索 (`recallMemory`)**：`POST /api/chat` 收到用戶訊息後，透過本機 CPU 上的 `Xenova/all-MiniLM-L6-v2` 將訊息轉為向量，依序從 `WFX`、`Experiences` 和 `Observations` 集合檢索相關記憶（利用記憶體內快取的集合 UUID 加速查詢），並附上可用之 `UTC` 時間戳。
2. **Phase 2 — 本地對話生成 (`LocModel`)**：將系統提示詞、檢索記憶與用戶訊息送往本機 `http://127.0.0.1:8686/v1/chat/completions`（啟用 Vulkan GPU 加速並關閉隱藏思考模式），生成回覆並即時傳回前端。
3. **Phase 3 — 背景用戶事實反思 (`triggerAsyncReflection`)**：聊天回覆成功後，背景非同步程序僅針對**用戶輸入（`userMsg`）**呼叫一次低溫度（`temperature: 0.1`）反思推論，依 `[World Facts]`、`[Experiences]` 和 `[Observations]` 分類抽取明確事實（個人喜好強制歸入 `[Observations]`），並過濾問候語與重複內容。
4. **Phase 4 — 跨類別排重與寫入 (`retainMemory`)**：寫入每筆新記憶前，程式會比對三大集合中的既有候選項目，若相似度低於 `0.90` 則透過 Xenova 產生向量並寫入 ChromaDB。背景反思不會阻塞聊天回應；若記憶引擎或反思失敗，伺服器會記錄錯誤。

## 應用程式 API

| 方法 | 路徑 | 說明 |
| --- | --- | --- |
| `POST` | `/api/chat` | 傳入 `{ "message": "..." }`，成功時回傳 `{ "reply": "..." }`。空訊息回傳 HTTP 400。 |
| `GET` | `/api/memories` | 回傳 `data` 物件，包含 `wfx`、`experiences`、`observations` 三個陣列。記憶項目包含 `id`、`text`、`metadata`、`timestamp`。 |
| `DELETE` | `/api/memories/:type/:id` | 刪除指定記憶。`:type` 為 `WFX`、`Experiences` 或 `Observations`。 |
| `POST` | `/api/memories/wipe-out` | 要求刪除三類集合中列出的所有記憶；此操作不可復原，失敗時可能只完成部分刪除。 |

目前聊天及記憶管理 API 沒有身分驗證或授權。請勿將伺服器暴露於不受信任的網路，尤其 `wipe-out` 可刪除記憶。

## ChromaDB v2 路徑

以下是相對於 `CHROMA_BASE_URL` 的路徑。程式使用的資料庫名稱為 `default`；tenant 預設值及集合前綴由 `memory-engine.js` 設定。

| 功能 | 方法 | 路徑 |
| --- | --- | --- |
| Heartbeat 探測 | `GET` | `/heartbeat` |
| 建立或確認資料庫 | `POST` | `/tenants/{tenant}/databases` |
| 建立或取得集合 | `POST` | `/tenants/{tenant}/databases/{database}/collections` |
| 寫入記憶 | `POST` | `/tenants/{tenant}/databases/{database}/collections/{collectionId}/add` |
| 查詢相似記憶 | `POST` | `/tenants/{tenant}/databases/{database}/collections/{collectionId}/query` |
| 讀取集合記憶 | `POST` | `/tenants/{tenant}/databases/{database}/collections/{collectionId}/get` |
| 刪除記憶 | `POST` | `/tenants/{tenant}/databases/{database}/collections/{collectionId}/delete` |

## 移除安裝

先在執行伺服器和 `llama-server` 的視窗按 `Ctrl+C`。`install.bat` 與 `uninstall.bat` 預期可以在 Windows 中找到並執行 `docker.exe`；它們不會自動透過 `wsl.exe` 操作 Debian 原生 Docker Engine。若使用 WSL 原生 Docker，請在 WSL 終端手動管理容器。

執行 `uninstall.bat` 時，腳本會詢問是否移除 `node_modules`、名稱為 `chromadb` 的舊版容器及其資料 volume；刪除 volume 前會要求確認。它不會管理名稱為 `longtermmem-chromadb` 的 WSL 容器，也會保留 `.env`、`telemetry.log` 和專案原始碼，不會解除安裝 Node.js、Docker Engine、llama.cpp 或模型檔案。

如要手動移除 WSL 原生 Docker 的 ChromaDB 容器但保留記憶資料，請在 Debian WSL 終端執行：

```bash
docker stop longtermmem-chromadb
docker rm longtermmem-chromadb
```

`~/chroma_data` 綁定掛載會保留。**刪除該目錄會永久刪除 ChromaDB 中的記憶資料**；只有確定不再需要資料時才執行：

```bash
rm -rf ~/chroma_data
```

若 Node.js 或 Docker Engine 也不再供其他程式使用，再自行解除安裝。移除它們可能影響其他依賴這些工具的程式。

## 注意事項與未來發展規劃 (What's Next)

- 本專案目前沒有定義 `npm test` 或 build 指令。
- ChromaDB 使用 `docker stop longtermmem-chromadb` 時不會常駐佔用 Docker 容器記憶體；需要時再以 `docker start longtermmem-chromadb` 啟動，不再需要 `.wslconfig` 限制 Docker Desktop 記憶體。
- ChromaDB `/get` 操作會將各類別集合記憶載入主控台；資料量大時會增加回應及瀏覽器負擔。
- 最後希望可以在 LongMemEval benchmark 進行評分。

### 🚀 建議的下一步優化藍圖 (Proposed Future Roadmap)

1. **偏好變更自動覆寫與衝突消解（Memory Conflict Auto-Replacement）**
   - 目前當用戶更改喜好（例如從「最愛喝港式奶茶」改為「現在改喝凍檸茶」）時，新記憶會與舊記憶並存。後續可在寫入前加入語意衝突偵測，自動刪除或標記過時的舊記憶卡片。

2. **建立自動化評估基準（Evaluation Suite / LongMemEval 模擬）**
   - 撰寫獨立的 `test-longmemeval.js` 腳本，加載多輪對話測試集並自動發送給 `/api/chat`，量化評估本地 4B 模型在長跨度下的記憶留存、衝突處理與事實檢索準確率。

3. **打撈閾值與動態 K 值最佳化（Dynamic K-Nearest Recall Tuning）**
   - 引入基於向量距離分數（Distance Score Threshold）的過濾機制，只將高相關度的核心記憶注入 Prompt，避免記憶庫突破上千條後造成小模型上下文污染。

4. **內存快取層與資料庫異步批次寫入（In-Memory Telemetry Cache）**
   - 將 `telemetry.log` 從每次對話直接物理 I/O `fs.appendFile` 改為內存緩衝區快取，定時或定量非同步批次沖刷至磁碟。

## Acknowledgements

Special thanks to **Gemini**, whose main help was central to this project. We sincerely appreciate its guidance and assistance throughout development.

## 📝 License

MIT — see [LICENSE](LICENSE).
