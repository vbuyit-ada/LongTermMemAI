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

## 📝 License

MIT — see [LICENSE](LICENSE).
