# Graph Report - DocuVibe  (2026-12-28)

## Corpus Check
- 26 files · ~12,073 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 6 file(s) not represented in the graph (top: (none) 3, .example 2, .css 1)

## Summary
- 265 nodes · 554 edges · 13 communities (8 shown, 5 thin omitted)
- Extraction: 100% EXTRACTED · 0% INFERRED · 0% AMBIGUOUS · INFERRED: 1 edges (avg confidence: 0.95)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `8e9a2e27`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- page.tsx
- package.json
- database.py
- main.py
- groq_client.py
- vision_agent.py
- compilerOptions
- next.config.mjs
- DocAnalyzer

## God Nodes (most connected - your core abstractions)
1. `get_conn()` - 20 edges
2. `run_vision_pipeline()` - 18 edges
3. `compilerOptions` - 16 edges
4. `run_civic_agent()` - 14 edges
5. `_execute_tool()` - 13 edges
6. `_run_with_fallback()` - 12 edges
7. `chat_with_fallback()` - 11 edges
8. `DocAnalyzer` - 11 edges
9. `_row()` - 10 edges
10. `agent_voice()` - 10 edges

## Surprising Connections (you probably didn't know these)
- `_llm_error()` --uses--> `LLMUnavailableError`  [INFERRED]
  backend/main.py → backend/services/groq_client.py
- `_execute_tool()` --calls--> `chat_with_fallback()`  [EXTRACTED]
  backend/agents/civic_agent.py → backend/services/groq_client.py
- `run_civic_agent()` --calls--> `chat_with_fallback()`  [EXTRACTED]
  backend/agents/civic_agent.py → backend/services/groq_client.py
- `agent_chat()` --calls--> `run_civic_agent()`  [EXTRACTED]
  backend/main.py → backend/agents/civic_agent.py
- `agent_voice()` --calls--> `run_civic_agent()`  [EXTRACTED]
  backend/main.py → backend/agents/civic_agent.py

## Import Cycles
- None detected.

## Communities (13 total, 5 thin omitted)

### Community 0 - "page.tsx"
Cohesion: 0.08
Nodes (46): DEFAULT_MODELS, errorMessage(), HomePage(), newId(), AgentTraceLog(), DEFAULT_META, TOOL_META, DEMO_SAMPLES (+38 more)

### Community 1 - "package.json"
Cohesion: 0.06
Nodes (36): dependencies, lucide-react@^0.460.0, next@^15.5.0, react@^19.0.0, react-dom@^19.0.0, react-markdown@^9.0.1, remark-gfm@^4.0.0, devDependencies (+28 more)

### Community 2 - "database.py"
Cohesion: 0.18
Nodes (26): _execute_tool(), _now_ms(), run_civic_agent(), _system_prompt(), transcribe_audio(), add_field(), attach_logs_to_document(), create_document() (+18 more)

### Community 3 - "main.py"
Cohesion: 0.09
Nodes (17): _env(), validate_config(), ActionItemUpdate, agent_chat(), agent_voice(), ChatRequest, FieldUpdate, get_document() (+9 more)

### Community 4 - "groq_client.py"
Cohesion: 0.17
Nodes (9): get_client(), LLMUnavailableError, _log_failure(), _rate_limit_message(), _retry_after_seconds(), _run_with_fallback(), _should_fall_back(), transcribe_with_fallback() (+1 more)

### Community 5 - "vision_agent.py"
Cohesion: 0.14
Nodes (15): _clamp_confidence(), crop_and_reexamine_region(), _encode_image(), _load_image(), _normalize_fields(), _now_ms(), persist_document_to_sqlite(), run_vision_pipeline() (+7 more)

### Community 6 - "compilerOptions"
Cohesion: 0.11
Nodes (18): compilerOptions, allowJs, esModuleInterop, incremental, isolatedModules, jsx, lib, module (+10 more)

### Community 11 - "DocAnalyzer"
Cohesion: 0.13
Nodes (14): API, Architecture, Backend, Demo samples (optional), Demo script, DocAnalyzer, Features, Frontend (+6 more)

## Knowledge Gaps
- **5 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `react` connect `page.tsx` to `package.json`?**
  _High betweenness centrality (0.041) - this node is a cross-community bridge._
- **Should `page.tsx` be split into smaller, more focused modules?**
  _Cohesion score 0.08106473079249849 - nodes in this community are weakly interconnected._
- **Why does `lucide-react` connect `page.tsx` to `package.json`?**
  _High betweenness centrality (0.021) - this node is a cross-community bridge._
- **Should `package.json` be split into smaller, more focused modules?**
  _Cohesion score 0.06219512195121951 - nodes in this community are weakly interconnected._
- **Why does `run_vision_pipeline()` connect `vision_agent.py` to `database.py`, `main.py`?**
  _High betweenness centrality (0.019) - this node is a cross-community bridge._
- **Should `main.py` be split into smaller, more focused modules?**
  _Cohesion score 0.09411764705882353 - nodes in this community are weakly interconnected._
- **Should `vision_agent.py` be split into smaller, more focused modules?**
  _Cohesion score 0.14022988505747128 - nodes in this community are weakly interconnected._