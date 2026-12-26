# sportello, the proof of concept

A small Nim server (Mummy) between people who decide and agents who make, and the page client
that talks to it. The page ("sportello: a page that talks back", `../index.nim`) explains it.

- `src/store.nim`: the event log (one JSON-lines file) and its rules: deciders decide, agents never.
- `src/server.nim`: pages, GitHub sign in (OAuth web flow), the people API, the agent API, WebSockets.
- `src/mcp.nim`: the same agent verbs as an MCP server (JSON-RPC over HTTP POST).
- `src/client.nim`: the page side (`nim js`): decision cards, ask boxes, ask about selected text,
  live replies; as a claude.ai artifact it sends to Claude instead; as a file it keeps notes to copy.
- `demo.nim`: a small page to try it with (writes `seed/demo.html`, which the server serves at `/p/demo/`).
- `tests/tstore.nim` (rules), `tests/e2e.js` (Playwright, phone screen, against a running server),
  `tests/modes.js` (the artifact and file modes).

```sh
sh ../deps.sh && nimble install mummy && sh build.sh
SPORTELLO_DEV_LOGIN=1 SPORTELLO_DECIDERS=pietroppeter SPORTELLO_AGENTS=claude:tok123 PORT=8091 build/sportello
nim r tests/tstore.nim
node tests/e2e.js http://localhost:8091 tok123        # add a folder to save screenshots
node tests/modes.js seed/demo.html
```

Settings (environment): `SPORTELLO_DATA` (default `./data`), `SPORTELLO_SEED` (pages copied in at start,
default `./seed`), `PORT`, `SPORTELLO_DECIDERS` (`login` for every page or `page=a+b,...`),
`SPORTELLO_AGENTS` (`name:token,...`), `GITHUB_CLIENT_ID` / `GITHUB_CLIENT_SECRET` (a GitHub OAuth app
whose callback is `https://<host>/auth/callback`), `SPORTELLO_WEBHOOK` (a URL POSTed each event people make),
`SPORTELLO_DEV_LOGIN=1` (local only: sign in as anyone).
