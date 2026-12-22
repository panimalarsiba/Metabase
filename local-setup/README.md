# Metabase local setup

This folder holds the local development setup used to run the Metabase
source code from this repository on this machine.

## Run Metabase from source

Requirements on this machine: OpenJDK 25, Clojure 1.12, Node 26, bun 1.4.

Backend (port 3000), in `~/metabase`:

```bash
clojure -J-Xmx2g -M:run 2>&1 | tee ~/Downloads/metabase-run-backend.log
```

Frontend hot dev server (port 8080), in `~/metabase`:

```bash
NODE_OPTIONS=--max-old-space-size=2048 WEBPACK_BUNDLE=hot ./node_modules/.bin/rspack serve 2>&1 | tee ~/Downloads/metabase-run-frontend.log
```

Open the app in a browser:

```
http://localhost:3000/setup/
```

Notes:
- The backend serves the HTML on port 3000. The 8080 server supplies the
  JavaScript bundles from `http://localhost:8080/app/dist/`.
- Port 8080 returning 404 for `/` is normal in dev mode.
- Health check: `curl http://127.0.0.1:3000/api/health` returns `{"status":"ok"}`.

Helper scripts: `scripts/run-backend.sh` and `scripts/run-frontend.sh`.

## Contents

- `db/metabase.db.mv.db`: H2 app database created by the local run. No admin
  user was created yet, so the app opens on the setup page.
- `logs/metabase-run-backend.log`: backend startup log. It shows
  `Metabase Initialization COMPLETE` and the setup URL.
- `logs/metabase-run-frontend.log`: rspack dev server log.
- `scripts/metabase-pocketflow-tryit.sh`: runs the chapter "Try it" tasks
  against the Metabase source tree.
- `scripts/run-backend.sh`, `scripts/run-frontend.sh`: small start scripts.

## Other folders in this repo

- `src/`, `frontend/`, `enterprise/`, `resources/`, ...: Metabase source code
  snapshot (upstream commit `2b1f7a71d67`), with `node_modules` and build
  output removed.
- `pocketflow/`: Metabase PocketFlow tutorial, chapter-by-chapter Try It
  report (Markdown and PDF), the Try It script, and its output.
- `cast/`: terminal recordings (`asciinema` cast files) for the Metabase
  local project setup.
