#!/bin/bash
# Runs the "Try it" task of each chapter of Metabase_PocketFlow_Tutorial.pdf
# one by one against the Metabase source tree.
#
# Per-chapter output:  ~/Downloads/metabase-pocketflow-output/chN-*.txt
# Combined report:     ~/Downloads/Metabase_PocketFlow_TryIt_Report.md
#                      ~/Downloads/Metabase_PocketFlow_TryIt_Report.pdf
set -uo pipefail

SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
OUT="$HOME/Downloads/metabase-pocketflow-output"
REPORT_MD="$HOME/Downloads/Metabase_PocketFlow_TryIt_Report.md"
REPORT_PDF="$HOME/Downloads/Metabase_PocketFlow_TryIt_Report.pdf"

REPO=""
for c in "$HOME/metabase" "$SCRIPT_DIR/pocketflow-analysis/metabase/src"; do
  if [ -d "$c/src/metabase" ]; then REPO="$c"; break; fi
done
if [ -z "$REPO" ]; then
  echo "Metabase source not found (looked in ~/metabase and pocketflow-analysis/metabase/src)."
  exit 1
fi
command -v rg >/dev/null || { echo "ripgrep (rg) is required"; exit 1; }

mkdir -p "$OUT"
echo "Repo: $REPO"
echo "Commit: $(git -C "$REPO" log -1 --oneline 2>/dev/null || echo 'unknown')"

# ---------------------------------------------------------------- Chapter 1
ch1() {
  echo "## Chapter 1: Start here - requires and start order"
  echo
  echo "Task: Open src/metabase/core/core.clj, list the requires, find print-setup-url."
  echo
  echo "-- Requires of metabase.core.core (loaded in this order) --"
  grep -E '^ +\[metabase\.' "$REPO/src/metabase/core/core.clj"
  echo
  echo "-- print-setup-url --"
  grep -n "print-setup-url" "$REPO/src/metabase/core/core.clj"
  sed -n '84,106p' "$REPO/src/metabase/core/core.clj"
  echo
  echo "Answer: drivers (mysql, postgres) and the app database load first, then api-routes,"
  echo "then server. print-setup-url runs last, when the instance needs a first admin."
}

# ---------------------------------------------------------------- Chapter 2
ch2() {
  echo "## Chapter 2: The API - /api/dashboard request path"
  echo
  echo "Task: Pick /api/dashboard, find the owning namespace and the function that returns one dashboard."
  echo
  echo "-- Route prefix in src/metabase/api_routes/routes.clj --"
  grep -n '"/dashboard"' "$REPO/src/metabase/api_routes/routes.clj"
  echo
  echo "-- Owning namespace: metabase.dashboards-rest.api --"
  grep -n 'defendpoint :get "/:id"' "$REPO/src/metabase/dashboards_rest/api.clj"
  sed -n '431,445p' "$REPO/src/metabase/dashboards_rest/api.clj"
  echo
  echo "-- get-dashboard (one level down) --"
  grep -n 'defn- get-dashboard' "$REPO/src/metabase/dashboards_rest/api.clj"
  sed -n '369,375p' "$REPO/src/metabase/dashboards_rest/api.clj"
}

# ---------------------------------------------------------------- Chapter 3
ch3() {
  echo "## Chapter 3: MBQL library - one saved query in the tests"
  echo
  echo "Task: Find one MBQL query in test/metabase/lib/, name source table, aggregation, breakout, and the filter function."
  echo
  echo "-- Example from test/metabase/lib/aggregation_test.cljc (lines 1011-1032) --"
  sed -n '1011,1032p' "$REPO/test/metabase/lib/aggregation_test.cljc"
  echo
  echo "-- Parts of that query --"
  echo "source table :orders"
  echo "aggregation  [:count {}]"
  echo "breakout     [:field ...] on orders.quantity, with binning"
  echo
  echo "-- Library function that adds a filter safely: metabase.lib.filter/filter --"
  grep -n '^(mu/defn filter' "$REPO/src/metabase/lib/filter.cljc"
  sed -n '457,463p' "$REPO/src/metabase/lib/filter.cljc"
}

# ---------------------------------------------------------------- Chapter 4
ch4() {
  echo "## Chapter 4: Query Processor - preprocess middleware order"
  echo
  echo "Task: Write down the middleware order from preprocess.clj; explain middleware/add_timezone_info.clj."
  echo
  echo "-- Preprocess middleware, top to bottom (src/metabase/query_processor/preprocess.clj) --"
  sed -n '/normalize-preprocessing-middleware/,/check-features\/check-features/p' \
    "$REPO/src/metabase/query_processor/preprocess.clj" | grep -E "#'|^ +;;"
  echo
  echo "-- middleware/add_timezone_info.clj --"
  grep -n "add-timezone-info" "$REPO/src/metabase/query_processor/middleware/add_timezone_info.clj"
  sed -n '20,23p' "$REPO/src/metabase/query_processor/middleware/add_timezone_info.clj"
  echo
  echo "Answer: add-timezone-info adds :results_timezone and :requested_timezone to the result"
  echo "metadata, so the browser shows dates in the zone the query ran in (or the requested zone)."
}

# ---------------------------------------------------------------- Chapter 5
ch5() {
  echo "## Chapter 5: Drivers - the Snowflake driver contract"
  echo
  echo "Task: Find register!, the parent declaration, and three multimethods implemented."
  echo
  echo "-- register! and parent --"
  grep -n "driver/register!" "$REPO/modules/drivers/snowflake/src/metabase/driver/snowflake.clj"
  sed -n '52p' "$REPO/modules/drivers/snowflake/src/metabase/driver/snowflake.clj"
  echo
  echo "-- First three multimethods implemented --"
  grep -n "^(defmethod" "$REPO/modules/drivers/snowflake/src/metabase/driver/snowflake.clj" | head -3
  echo
  echo "-- Count of multimethods in the file --"
  grep -c "^(defmethod" "$REPO/modules/drivers/snowflake/src/metabase/driver/snowflake.clj"
  echo
  echo "Answer: the driver registers as :snowflake with parent :sql-jdbc (plus the legacy helper),"
  echo "and implements driver multimethods such as host-carrying-parameters, non-host-parameters,"
  echo "and disallowed-connection-parameters."
}

# ---------------------------------------------------------------- Chapter 6
ch6() {
  echo "## Chapter 6: App database and models - Collection table and read check"
  echo
  echo "Task: Find the Collection model table name and where collection permissions are checked."
  echo
  echo "-- Table name for :model/Collection --"
  grep -n "t2/table-name :model/Collection" "$REPO/src/metabase/collections/models/collection.clj"
  echo
  echo "-- GET /api/collection/:id uses api/read-check before returning --"
  grep -n 'defendpoint :get "/:id"' -A 7 "$REPO/src/metabase/collections_rest/api.clj"
  echo
  echo "-- read-check helper (src/metabase/api/common.clj) --"
  grep -n "^(defn read-check" "$REPO/src/metabase/api/common.clj"
  sed -n '388,404p' "$REPO/src/metabase/api/common.clj"
}

# ---------------------------------------------------------------- Chapter 7
ch7() {
  echo "## Chapter 7: Frontend - dashboard route to component and Redux slice"
  echo
  echo "Task: Find the dashboard route, its component folder, and the Redux slice."
  echo
  echo "-- frontend/src/metabase/dashboard/routes.ts --"
  cat "$REPO/frontend/src/metabase/dashboard/routes.ts"
  echo
  echo "-- Route mounted in routes.tsx --"
  grep -n "getDashboardRoute()" "$REPO/frontend/src/metabase/routes.tsx"
  echo
  echo "-- Dashboard Redux slice: frontend/src/metabase/dashboard/reducers.ts --"
  grep -n "combinedDashboardReducer = combineReducers" -A 22 \
    "$REPO/frontend/src/metabase/dashboard/reducers.ts"
  echo
  echo "-- Slice mounted as 'dashboard' in the store --"
  grep -n "dashboardReducers as dashboard" "$REPO/frontend/src/metabase/reducers-common.ts"
}

# ---------------------------------------------------------------- Chapter 8
ch8() {
  echo "## Chapter 8: Enterprise - sandbox hook and its implementation"
  echo
  echo "Task: Find the defenterprise hook in open-source code and its enterprise implementation."
  echo
  echo "-- OSS hook: src/metabase/query_processor/middleware/enterprise.clj --"
  grep -n "defenterprise apply-sandboxing" "$REPO/src/metabase/query_processor/middleware/enterprise.clj"
  sed -n '26,32p' "$REPO/src/metabase/query_processor/middleware/enterprise.clj"
  echo
  echo "-- Enterprise implementation --"
  grep -n "defenterprise apply-sandboxing" \
    "$REPO/enterprise/backend/src/metabase_enterprise/sandbox/query_processor/middleware/sandboxing.clj"
  sed -n '534,545p' \
    "$REPO/enterprise/backend/src/metabase_enterprise/sandbox/query_processor/middleware/sandboxing.clj"
}

# ---------------------------------------------------------------- Runner
run_chapter() {
  local num="$1" slug="$2" fn="$3" file="$OUT/ch$1-$2.txt"
  echo
  echo "========== Chapter $num: $slug =========="
  "$fn" 2>&1 | tee "$file"
}

{
  echo "# Metabase PocketFlow Tutorial - Chapter-by-chapter Try It Report"
  echo
  echo "Source: $(git -C "$REPO" log -1 --oneline 2>/dev/null || echo 'unknown')"
  echo
  echo "Repo: $REPO"
  echo
  echo "Run date: $(date -u '+%Y-%m-%d %H:%M UTC')"
  echo
} > "$REPORT_MD"

run_chapter 1 "start-here" ch1
run_chapter 2 "api-routes" ch2
run_chapter 3 "mbql-library" ch3
run_chapter 4 "query-processor" ch4
run_chapter 5 "drivers" ch5
run_chapter 6 "app-db-models" ch6
run_chapter 7 "frontend" ch7
run_chapter 8 "enterprise" ch8

for f in "$OUT"/ch1-*.txt "$OUT"/ch2-*.txt "$OUT"/ch3-*.txt "$OUT"/ch4-*.txt \
         "$OUT"/ch5-*.txt "$OUT"/ch6-*.txt "$OUT"/ch7-*.txt "$OUT"/ch8-*.txt; do
  echo >> "$REPORT_MD"
  echo '```text' >> "$REPORT_MD"
  cat "$f" >> "$REPORT_MD"
  echo '```' >> "$REPORT_MD"
done

# Optional PDF of the combined report.
PYLIBS="$SCRIPT_DIR/pocketflow-analysis/.pylibs"
if [ -d "$PYLIBS" ] && python3 -c "import sys; sys.path.insert(0,'$PYLIBS'); import fpdf" 2>/dev/null; then
  python3 - "$REPORT_MD" "$REPORT_PDF" "$PYLIBS" <<'PY'
import sys
from pathlib import Path
sys.path.insert(0, sys.argv[3])
from fpdf import FPDF

md = Path(sys.argv[1]).read_text(encoding="utf-8").splitlines()
pdf = FPDF()
pdf.set_auto_page_break(auto=True, margin=15)
pdf.set_margins(12, 15, 12)
pdf.add_page()

for raw in md:
    line = raw.rstrip()
    s = line.strip()
    if s.startswith("```"):
        continue
    if not s:
        pdf.ln(2)
        continue
    if s.startswith("# "):
        pdf.set_font("Helvetica", "B", 15)
        pdf.set_text_color(20, 60, 120)
        pdf.multi_cell(0, 8, s[2:].encode("latin-1", "replace").decode("latin-1"),
                       new_x="LMARGIN", new_y="NEXT")
    elif s.startswith("## "):
        pdf.ln(1)
        pdf.set_font("Helvetica", "B", 12)
        pdf.set_text_color(30, 30, 30)
        pdf.multi_cell(0, 7, s[3:].encode("latin-1", "replace").decode("latin-1"),
                       new_x="LMARGIN", new_y="NEXT")
    else:
        pdf.set_font("Courier", "", 8)
        pdf.set_text_color(40, 40, 40)
        pdf.multi_cell(0, 4.2, s.encode("latin-1", "replace").decode("latin-1"),
                       new_x="LMARGIN", new_y="NEXT")

pdf.output(sys.argv[2])
PY
  [ -f "$REPORT_PDF" ] && echo "PDF: $REPORT_PDF"
else
  echo "PDF skipped: fpdf not found in $PYLIBS"
fi

echo
echo "Done. Chapter files: $OUT"
echo "Report: $REPORT_MD"
