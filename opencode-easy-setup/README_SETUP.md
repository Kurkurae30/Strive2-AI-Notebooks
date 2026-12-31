# OpenCode 1-Click Universal API Manager (Strive 2.0)

Safely add, view, or remove **ANY OpenAI-compatible `/v1` API** in OpenCode — **without editing JSON or losing your existing APIs, MCP servers, or plugins!**

## Menu Options
Double-click **`setup_opencode.bat`**:
- **`[1]` Add Inferway** — `Qwen4 35B-A3B Uncensored` *(1.5M tokens/day FREE)*
- **`[2]` Add Kaggle Backup** — `Meta Muse Glimmer 1.5 30B Uncensored` *(from https://youtu.be/lyoLWPKKIwM)*
- **`[3]` Add ANY Custom `/v1` API** — OpenRouter, Groq, DeepSeek, Ollama, LM Studio, vLLM, etc. *(add as many as you want!)*
- **`[4]` View Installed Providers & Models** *(API keys are hidden for screen-recording safety)*
- **`[5]` Remove a Provider**
- **`[0]` Exit**

## Safety Guarantee
- Creates a timestamped backup (`opencode.json.bak_YYYYMMDD_HHMMSS`) before saving any change.
- **Merges cleanly** into `%USERPROFILE%\.config\opencode\opencode.json` (UTF-8 without BOM).
- Preserves existing `provider`, `mcp`, `plugins`, `compaction`, `permission`, and appends to `enabled_providers` if present.
