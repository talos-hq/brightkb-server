# brightkb-server

Runs [BrightKB](https://brightkb.com) — the offline, citation-backed knowledge base — as a
networked service with a persistent disk, so an agent that is *not* on the same computer can
query it over BrightKB's OpenAI-compatible API.

Deployed as a Render web service: Docker, one persistent disk at `/data`, health check on
`/v1/models`.

Nothing of BrightKB is vendored here. The official Linux binary is downloaded, version-pinned,
at image build time; the knowledge modules (`.ikm`) are downloaded to the disk on first boot.

## Endpoints

| Path | What |
|---|---|
| `https://<service>.onrender.com/v1/models` | liveness; returns `ika-knowledge-base` |
| `https://<service>.onrender.com/v1/chat/completions` | ask a question (OpenAI chat shape) |
| `https://<service>.onrender.com:8080/` | BrightKB's own web UI (not routed by Render) |

Any non-empty string works as the API key. Only the **last** user message is read, and nothing is
remembered between requests — ask one focused question per call.

```bash
curl -s https://<service>.onrender.com/v1/models
curl -s https://<service>.onrender.com/v1/chat/completions \
  -H 'Content-Type: application/json' \
  -d '{"model":"ika-knowledge-base","messages":[{"role":"user","content":"What is turmeric good for?"}]}'
```

## Environment

| Variable | Default | Meaning |
|---|---|---|
| `PORT` | `10000` | API port; a hosted platform sets this and routes to it |
| `WEB_PORT` | `8080` | BrightKB's web UI port (inside the container) |
| `BRIGHTKB_MODULES_DIR` | `/data/modules` | where the `.ikm` modules and their index live |
| `BRIGHTKB_MODULES` | two modules | space-separated `<url>:<size_bytes>` pairs, from `https://brightkb.com/files/versions.json` |
| `BRIGHTKB_FETCH_MODULES` | `1` | download the missing modules on first boot |
| `BRIGHTKB_ACCEPT_TERMS` | `0` | `1` starts BrightKB with `--accept-terms` |

**Terms of use.** BrightKB asks each installation to accept its terms (`Settings > Disclaimers`
in its UI). This image deliberately does **not** accept them for you: until
`BRIGHTKB_ACCEPT_TERMS=1` is set (only after you have read them), the API answers every query
with `403 terms_not_accepted`.

**Licence.** BrightKB's content and code carry non-commercial terms (PolyForm Noncommercial
1.0.0, CC BY-NC 4.0). Serving it as a public endpoint behind a commercial product is a licensing
question for the operator, not something this repo settles.

## Module downloads

Modules are ~140–210 MB each; the search index is built next to them on the disk. Two are
published at the time of writing:

- `alternative-medicine-1.1.0.ikm` — 2.2 M facts, 139 622 393 bytes
- `food-nutrition.ikm` — 3.5 M facts, 212 352 883 bytes

Refresh the list from `https://brightkb.com/files/versions.json` (`modules[]` → `url`,
`size_bytes`). A size mismatch aborts that download instead of caching a truncated file.

## Run locally

```bash
docker build -t brightkb-server .
mkdir -p /tmp/brightkb-data
docker run --rm -p 10000:10000 -v /tmp/brightkb-data:/data \
  -e BRIGHTKB_MODULES="https://brightkb.com/files/alternative-medicine-1.1.0.ikm:139622393" \
  brightkb-server
curl -s http://127.0.0.1:10000/v1/models
```

First boot downloads the modules before the server binds; later boots read them off the disk.

## Deploy on Render

```bash
render blueprints create --file render.yaml     # or: Dashboard > New > Blueprint
```

The blueprint asks for a `standard` instance (the two published modules index to a few GB of RAM
territory under load) and a 5 GB disk mounted at `/data`. A disk requires a paid instance type on
Render; free instances cannot attach one.
