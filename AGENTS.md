# Context from LexOneWeb-API

See `../LexOneWeb-API/AGENTS.md` for full details on the web/api repo. Recent web changes that may need iOS parity:
- New logged-in home dashboard: profile card, "Lawyers Contacted" history, inbox preview.
- AI "Find Lawyers" chat is live: `POST https://api.lex-one.online/web/api/v1/lawyers/agent`. iOS calls it from `AgentChatPage.swift` (`LAWYERS_AGENT_API`). The contract is in `../LexOneWeb-API/Endpoints.md`, section "AI Lawyer Agent (chat)".
- "Delete Account" moved into the "My Account" menu (previously a standalone button).

Endpoint reference for all platforms: `../LexOneWeb-API/Endpoints.md`. The API host is `api.lex-one.online`, not `lex-one.online`.
