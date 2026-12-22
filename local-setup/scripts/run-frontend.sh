#!/bin/bash
# Start the Metabase frontend hot dev server on port 8080.
cd "$HOME/metabase" || exit 1
NODE_OPTIONS=--max-old-space-size=2048 WEBPACK_BUNDLE=hot ./node_modules/.bin/rspack serve 2>&1 | tee "$HOME/Downloads/metabase-run-frontend.log"
