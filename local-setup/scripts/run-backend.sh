#!/bin/bash
# Start the Metabase backend in dev mode on port 3000.
cd "$HOME/metabase" || exit 1
clojure -J-Xmx2g -M:run 2>&1 | tee "$HOME/Downloads/metabase-run-backend.log"
