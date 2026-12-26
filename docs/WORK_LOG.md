# Work log

| Time (UTC) | Event |
|---|---|
| 2026-12-26 10:40:09 | Session start (`date -u`). Read BRIEF.md, INSTRUCTIONS.md, README.md. |
| 10:41–10:50 | Probed environment: 4D 21.3 LTS at `/Applications/4D 21.3 LTS (100719)`, Node 26, network to the three APIs. OpenRouter MCP: `OPENROUTER_API_KEY` not set, server reports 401 AUTH_HEADER_REJECTED. |
| 10:50–11:10 | Wrote catalog generator, domain services, external feeds, seeder, acceptance tests, print forms and Shell. Compiled with tool4d; fixed compiler errors (Sqrt → Square root, Atan2 → Arctan, Case-of expressions, GOTO PAGE → FORM GOTO PAGE, GTIN uniqueness, print-form errors). |
| 11:10 | Acceptance run: 44/44 passed; reopen run 5/5 passed (`Evidence/test-results.json`, `Evidence/reopen-results.json`). |
| 11:12 | Launched 4D GUI on a fresh data file; OS accessibility not granted, so the window could not be inspected. Stopped that instance. Launch and window content NOT verified visually. |
| 11:15–11:20 | Astro site built (`site/`), previewed locally on port 4321 (5 routes + PDF returned HTTP 200). Not deployed. |
| 11:20–11:30 | Wrote docs and README. |

## Tokens

- Harness budget counter: 15,000,000 at start; 14,681,410 at the last check, so about 318,600 tokens were consumed in this session. The counter does not split input from output or by model.
- OpenRouter usage: none. The connector was not reachable (no API key), so no OpenRouter calls were made.

## Time

- Start 2026-12-26 10:40:09 UTC. Last check 10:57:54 UTC (about 18 minutes of wall-clock). The documentation pass after that adds a few minutes; see README for the final figure.
