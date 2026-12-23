# LexOne iOS — agent guide

Start with the workspace [`../AGENTS.md`](../AGENTS.md). It describes the product, shared architecture docs, canonical API reference, and active backlog.

## Shared references

- Cross-platform implemented behavior: [`../docs/architecture/implemented-flows.md`](../docs/architecture/implemented-flows.md)
- API contracts: [`../LexOneWeb-API/Endpoints.md`](../LexOneWeb-API/Endpoints.md)
- Live AI lawyer agent flow: [`../docs/architecture/ai-lawyer-agent.md`](../docs/architecture/ai-lawyer-agent.md)
- API infrastructure: [`../LexOneWeb-API/INFRA.md`](../LexOneWeb-API/INFRA.md)
- Active backlog: [GitHub Project #6](https://github.com/users/isoto-muuyal/projects/6). `MobileBacklog.MD` is retained as historical reference only.

Before implementing or changing a backend interaction, confirm the contract in `LexOneWeb-API/Endpoints.md` and verify current server behavior in `LexOneWeb-API/node_api/`. The API host is `api.lex-one.online`. The AI lawyer chat is live at `POST /web/api/v1/lawyers/agent`; follow the shared contract and architecture document.

## Project scope

This repository contains the native iOS app. Keep iOS UI and data-layer conventions local to this repo, while keeping shared product flows and API behavior aligned with the workspace documentation.
