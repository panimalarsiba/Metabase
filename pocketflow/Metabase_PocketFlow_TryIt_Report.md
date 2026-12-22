# Metabase PocketFlow Tutorial - Chapter-by-chapter Try It Report

Source: 2b1f7a71d67 docs: Document IAM instance profile authentication for Redshift (#89132)

Repo: /home/pani-malar-siba/metabase

Run date: 2026-12-22 15:27 UTC


```text
## Chapter 1: Start here - requires and start order

Task: Open src/metabase/core/core.clj, list the requires, find print-setup-url.

-- Requires of metabase.core.core (loaded in this order) --
   [metabase.analytics-interface.core :as analytics]
   [metabase.analytics.core :as analytics.core]
   [metabase.api-routes.core :as api-routes]
   [metabase.app-db.core :as mdb]
   [metabase.classloader.core :as classloader]
   [metabase.cloud-migration.core :as cloud-migration]
   [metabase.config.core :as config]
   [metabase.core.config-from-file :as config-from-file]
   [metabase.core.init]
   [metabase.core.perf :as perf]
   [metabase.driver.mysql]
   [metabase.driver.postgres]
   [metabase.embedding.settings :as embed.settings]
   [metabase.events.core :as events]
   [metabase.global-system.system :as global-system]
   [metabase.initialization-status.core :as init-status]
   [metabase.llm.startup :as llm.startup]
   [metabase.logger.core :as logger]
   [metabase.mcp.http-handler :as mcp.http-handler]
   [metabase.notification.core :as notification]
   [metabase.oauth-server.api :as oauth-server.api]
   [metabase.plugins.core :as plugins]
   [metabase.premium-features.core :as premium-features :refer [defenterprise]]
   [metabase.queue-listener.core :as queue-listener]
   [metabase.sample-data.core :as sample-data]
   [metabase.search.embeddings.startup :as embeddings.startup]
   [metabase.server.core :as server]
   [metabase.settings.core :as setting]
   [metabase.setup.core :as setup]
   [metabase.sso.auth-wrapper :as auth-wrapper]
   [metabase.startup.core :as startup]
   [metabase.system.core :as system]
   [metabase.task.core :as task]
   [metabase.tracing.core :as tracing]
   [metabase.util :as u]
   [metabase.util.log :as log]
   [metabase.util.system-info :as u.system-info]
   [metabase.warehouses.models.database :as database])

-- print-setup-url --
84:(defn- print-setup-url
104:  (print-setup-url))
(defn- print-setup-url
  "Print the setup url during instance initialization."
  []
  (let [hostname  (or (config/config-str :mb-jetty-host) "localhost")
        port      (config/config-int :mb-jetty-port)
        site-url  (or (system/site-url)
                      (str "http://"
                           hostname
                           (when-not (= 80 port) (str ":" port))))
        setup-url (str site-url "/setup/")]
    (log/info (u/format-color 'green
                              (str "Please use the following URL to setup your Metabase installation:"
                                   "\n\n"
                                   setup-url
                                   "\n\n")))))

(defn- create-setup-token-and-log-setup-url!
  "Create and set a new setup token and log it."
  []
  (setup/create-token!)   ; we need this here to create the initial token
  (print-setup-url))

;; Named here because no one module can see both sides of an edge: the web server's requests, for one, run queries on

Answer: drivers (mysql, postgres) and the app database load first, then api-routes,
then server. print-setup-url runs last, when the instance needs a first admin.
```

```text
## Chapter 2: The API - /api/dashboard request path

Task: Pick /api/dashboard, find the owning namespace and the function that returns one dashboard.

-- Route prefix in src/metabase/api_routes/routes.clj --
226:   "/dashboard"            (+auth 'metabase.dashboards-rest.api)

-- Owning namespace: metabase.dashboards-rest.api --
432:(api.macros/defendpoint :get "/:id"
                      :metabase/validate-defendpoint-has-response-schema]}
(api.macros/defendpoint :get "/:id"
  "Get Dashboard with ID."
  [{:keys [id]} :- [:map {:closed true}
                    [:id ms/IdOrEntityId]]
   {dashboard-load-id :dashboard_load_id} :- [:map {:closed true}
                                              [:dashboard_load_id {:optional true} [:maybe ms/NonBlankString]]]
   _body]
  (with-dashboard-load-id dashboard-load-id
    (let [resolved-id (eid-translation/->id-or-404 :model/Dashboard id)
          dashboard (get-dashboard resolved-id)]
      (u/prog1 (first (revisions/with-last-edit-info [dashboard] :dashboard))
        (events/publish-event! :event/dashboard-read {:object-id (:id dashboard) :user-id api/*current-user-id*})))))

(api.macros/defendpoint :post "/:id/pdf" :- :any

-- get-dashboard (one level down) --
331:(defn- get-dashboard*
369:(defn- get-dashboard
(defn- get-dashboard
  "Get Dashboard with ID.

  Memoized per `*dashboard-load-key*` with a TTL of 10 seconds."
  [id]
  ((get-dashboard-fn *dashboard-load-key*) id))

```

```text
## Chapter 3: MBQL library - one saved query in the tests

Task: Find one MBQL query in test/metabase/lib/, name source table, aggregation, breakout, and the filter function.

-- Example from test/metabase/lib/aggregation_test.cljc (lines 1011-1032) --
    (let [mp    meta/metadata-provider
          query (lib/query
                 mp
                 {:lib/type :mbql/query
                  :database (meta/id)
                  :stages   [{:lib/type     :mbql.stage/mbql
                              :source-table (meta/id :orders)
                              :aggregation  [[:count {}]]
                              :breakout     [[:field
                                              {:binning {:strategy :num-bins, :num-bins 10}}
                                              (meta/id :orders :quantity)]
                                             [:field
                                              {:binning {:strategy :num-bins, :num-bins 50}}
                                              (meta/id :orders :quantity)]]}
                             {:lib/type    :mbql.stage/mbql
                              :aggregation [[:min
                                             {}
                                             [:field
                                              {:base-type :type/Integer}
                                              "QUANTITY"]]
                                            [:max
                                             {}

-- Parts of that query --
source table :orders
aggregation  [:count {}]
breakout     [:field ...] on orders.quantity, with binning

-- Library function that adds a filter safely: metabase.lib.filter/filter --
457:(mu/defn filter :- :metabase.lib.schema/query
478:(mu/defn filters :- [:maybe [:ref ::lib.schema/filters]]
513:(mu/defn filterable-columns :- [:maybe [:sequential [:ref ::lib.schema.metadata/column]]]
558:(mu/defn filter-clause :- ::lib.schema.expression/boolean
578:(mu/defn filter-parts :- ::filter-parts
(mu/defn filter :- :metabase.lib.schema/query
  "Sets `boolean-expression` as a filter on `query`. Ignores duplicate filters (ignoring :lib/uuid)."
  ([query :- :metabase.lib.schema/query
    boolean-expression :- ::lib.common/op-arg]
   (metabase.lib.filter/filter query nil boolean-expression))

  ([query :- :metabase.lib.schema/query
```

```text
## Chapter 4: Query Processor - preprocess middleware order

Task: Write down the middleware order from preprocess.clj; explain middleware/add_timezone_info.clj.

-- Preprocess middleware, top to bottom (src/metabase/query_processor/preprocess.clj) --
  [#'normalize/normalize-preprocessing-middleware
   #'qp.perms.preprocess/remove-internal-keys
   #'qp.perms.preprocess/record-referenced-card-ids
   #'qp.constraints/maybe-add-default-userland-constraints
   #'validate/validate-query
   #'prefetch-metadata/prefetch-metadata
   #'fetch-source-query/resolve-source-cards
   #'drop-fields-in-summaries/drop-fields-in-summaries
   #'expand-aggregations/expand-aggregations
   #'metrics/adjust
   #'measures/adjust
   #'expand-macros/expand-macros
   #'nest-for-pivot/nest-for-pivot
   #'qp.resolve-referenced/resolve-referenced-card-resources
   #'parameters/substitute-parameters
   #'qp.resolve-source-table/resolve-source-tables
   #'qp.auto-bucket-datetimes/auto-bucket-datetimes
   #'reconcile-bucketing/reconcile-breakout-and-order-by-bucketing
   #'qp.middleware.enterprise/apply-impersonation
   #'qp.middleware.enterprise/attach-destination-db-middleware
   ;; run before `apply-sandboxing` so its `::original-metadata` snapshot sees the outer stage's `:fields`
   ;; and picks up model-level column overrides (display_name, semantic_type). #79060
   #'qp.add-implicit-clauses/add-implicit-clauses
   #'qp.middleware.enterprise/apply-sandboxing
   #'qp.add-implicit-clauses/add-implicit-clauses ; #61398
   ;; this needs to be done twice, once before adding remaps (since we want to add remaps inside joins) and then again
   ;; after adding any implicit joins. Implicit joins do not need to get remaps since we only use them for fetching
   ;; specific columns.
   #'resolve-joins/resolve-joins
   #'qp.add-remaps/add-remapped-columns
   #'qp.resolve-fields/resolve-fields
   #'binning/update-binning-strategy
   #'desugar/desugar
   #'qp.add-default-temporal-unit/add-default-temporal-unit
   #'qp.add-implicit-joins/add-implicit-joins
   #'resolve-joins/resolve-joins
   ;; rerun add-implicit-clauseds to add implicit fields clauses to implicit joins #67002
   #'qp.add-implicit-clauses/add-implicit-clauses
   #'fix-bad-field-id-refs/fix-bad-field-id-refs
   #'qp.remove-inactive-field-refs/remove-inactive-field-refs
   ;; yes, this is called a second time, because we need to handle any joins that got added
   #'qp.middleware.enterprise/apply-sandboxing
   #'qp.persistence/substitute-persisted-query
   #'qp.cumulative-aggregations/rewrite-cumulative-aggregations
   #'qp.wrap-value-literals/wrap-value-literals
   #'auto-parse-filter-values/auto-parse-filter-values
   #'validate-temporal-bucketing/validate-temporal-bucketing
   #'optimize-temporal-clauses/optimize-temporal-clauses
   #'limit/add-default-limit
   #'qp.middleware.enterprise/apply-download-limit
   #'qp.middleware.enterprise/apply-workspace-remapping
   #'check-features/check-features])

-- middleware/add_timezone_info.clj --
1:(ns metabase.query-processor.middleware.add-timezone-info
20:(defn add-timezone-info
24:  (fn add-timezone-info-rff* [metadata]
(defn add-timezone-info
  "Add `:results_timezone` and `:requested_timezone` info to query results. When the requested timezone is another name
  for the timezone the query ran in, `:results_timezone` uses the requested name."
  [_query rff]

Answer: add-timezone-info adds :results_timezone and :requested_timezone to the result
metadata, so the browser shows dates in the zone the query ran in (or the requested zone).
```

```text
## Chapter 5: Drivers - the Snowflake driver contract

Task: Find register!, the parent declaration, and three multimethods implemented.

-- register! and parent --
52:(driver/register! :snowflake, :parent #{:sql-jdbc ::sql-jdbc.legacy/use-legacy-classes-for-read-and-set})
(driver/register! :snowflake, :parent #{:sql-jdbc ::sql-jdbc.legacy/use-legacy-classes-for-read-and-set})

-- First three multimethods implemented --
57:(defmethod driver/host-carrying-parameters :snowflake
61:(defmethod driver/non-host-parameters :snowflake
66:(defmethod driver/disallowed-connection-parameters :snowflake

-- Count of multimethods in the file --
115

Answer: the driver registers as :snowflake with parent :sql-jdbc (plus the legacy helper),
and implements driver multimethods such as host-carrying-parameters, non-host-parameters,
and disallowed-connection-parameters.
```

```text
## Chapter 6: App database and models - Collection table and read check

Task: Find the Collection model table name and where collection permissions are checked.

-- Table name for :model/Collection --
306:(methodical/defmethod t2/table-name :model/Collection [_model] :collection)
1470:                    :from   [[(t2/table-name :model/Collection) :col]]
1476:                                                                           (t2/table-name :model/Collection)

-- GET /api/collection/:id uses api/read-check before returning --
600:(api.macros/defendpoint :get "/:id" :- ::Collection
601-  "Fetch a specific Collection with standard details added"
602-  {:scope api-scope/data-app}
603-  [{:keys [id]} :- [:map {:closed true}
604-                    [:id ms/IdOrEntityId]]]
605-  (let [resolved-id (eid-translation/->id-or-404 :model/Collection id)]
606-    (collection-detail (api/read-check :model/Collection resolved-id))))
607-

-- read-check helper (src/metabase/api/common.clj) --
388:(defn read-check
410:(defn read-check-named
(defn read-check
  "Check whether we can read an existing `obj`, or `entity` with `id`. If the object doesn't exist, throw a 404; if we
  don't have proper permissions, throw a 403. This will fetch the object if it was not already fetched, hydrates its
  `:can_read`, and returns `obj` if the check is successful."
  ([obj]
   (check-404 obj)
   (try
     (check-403 (mi/can-read? (t2/hydrate obj :can_read)))
     (catch clojure.lang.ExceptionInfo e
       (log/errorf "Read permissions failure: %s" (ex-message e))
       (events/publish-event! :event/read-permission-failure {:user-id    *current-user-id*
                                                              :object     obj
                                                              :has-access false})
       (throw e)))
   obj)

  ([entity id]
```

```text
## Chapter 7: Frontend - dashboard route to component and Redux slice

Task: Find the dashboard route, its component folder, and the Redux slice.

-- frontend/src/metabase/dashboard/routes.ts --
import { lazyModalRoute } from "metabase/common/components/ModalRoute";
import type { RouteObject } from "metabase/router";

/**
 * The dashboard, in its own chunk. Its three modal children defer separately, so
 * opening one does not depend on the page chunk having arrived.
 */
export const dashboardApp = () =>
  import(
    /* webpackChunkName: "dashboard" */ "metabase/dashboard/containers/DashboardApp/DashboardApp"
  ).then(({ DashboardApp }) => ({ Component: DashboardApp }));

export const dashboardMoveModal = () =>
  import(
    /* webpackChunkName: "dashboard-move-modal" */ "metabase/dashboard/components/DashboardMoveModal"
  ).then(({ DashboardMoveModalConnected }) => DashboardMoveModalConnected);

export const dashboardCopyModal = () =>
  import(
    /* webpackChunkName: "dashboard-copy-modal" */ "metabase/dashboard/components/DashboardCopyModal"
  ).then(({ DashboardCopyModalConnected }) => DashboardCopyModalConnected);

export const dashboardArchiveModal = () =>
  import(
    /* webpackChunkName: "dashboard-archive-modal" */ "metabase/dashboard/containers/ArchiveDashboardModal"
  ).then(
    ({ ArchiveDashboardModalConnected }) => ArchiveDashboardModalConnected,
  );

export const getDashboardRoute = (): RouteObject => ({
  path: "dashboard/:slug",
  lazy: dashboardApp,
  children: [
    lazyModalRoute("move", dashboardMoveModal),
    lazyModalRoute("copy", dashboardCopyModal),
    lazyModalRoute("archive", dashboardArchiveModal),
  ],
});

-- Route mounted in routes.tsx --
364:              getDashboardRoute(),

-- Dashboard Redux slice: frontend/src/metabase/dashboard/reducers.ts --
267:const combinedDashboardReducer = combineReducers({
268-  dashboardId,
269-  missingActionParameters,
270-  autoApplyFilters,
271-  slowCards,
272-  isNavigatingBackToDashboard,
273-  prefetchedDashboard,
274-  isAddParameterPopoverOpen,
275-  editingDashboard,
276-  loadingControls,
277-  sidebar,
278-  timelineEvents,
279-  parameterValues,
280-  dashboards,
281-  loadingDashCards,
282-  dashcards,
283-  dashcardData,
284-  linkTargets,
285-  draftParameterValues,
286-  // Combined reducer needs to init state for every slice
287-  selectedTabId: (state = INITIAL_DASHBOARD_STATE.selectedTabId) => state,
288-  tabDeletions: (state = INITIAL_DASHBOARD_STATE.tabDeletions) => state,
289-});

-- Slice mounted as 'dashboard' in the store --
6:import { dashboardReducers as dashboard } from "metabase/dashboard/reducers";
```

```text
## Chapter 8: Enterprise - sandbox hook and its implementation

Task: Find the defenterprise hook in open-source code and its enterprise implementation.

-- OSS hook: src/metabase/query_processor/middleware/enterprise.clj --
26:(defenterprise apply-sandboxing
(defenterprise apply-sandboxing
  "Pre-processing middleware. Replaces source tables a User was querying against with source queries that (presumably)
  restrict the rows returned, based on presence of sandboxes."
  metabase-enterprise.sandbox.query-processor.middleware.sandboxing
  [query]
  query)


-- Enterprise implementation --
534:(defenterprise apply-sandboxing
(defenterprise apply-sandboxing
  "Pre-processing middleware. Replaces source tables a User was querying against with source queries that (presumably)
  restrict the rows returned, based on presence of sandboxes."
  ;; run this even when the `:sandboxes` feature is not enabled, so that we can assert that it *is* enabled if
  ;; sandboxing is configured. (Throwing here is better than silently ignoring the configured sandbox.)
  :feature :none
  [query]
  (apply-sandboxing* query))

;;;; Post-processing

(mu/defn- merge-metadata :- [:map
```
