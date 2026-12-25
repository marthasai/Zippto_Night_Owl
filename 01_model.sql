-- DuckDB 1.4.3. Run from the project root after unpacking the supplied ZIP into raw/.
SET threads=4;
SET preserve_insertion_order=true;
CREATE TABLE raw_orders AS SELECT row_number() OVER () AS src_row, *
FROM read_csv('raw/orders.csv', types={'created_at':'VARCHAR','gmv':'DECIMAL(15,2)',
  'discount':'DECIMAL(15,2)','delivery_fee':'DECIMAL(15,2)'});
CREATE TABLE stores AS FROM read_csv_auto('raw/stores.csv');
CREATE TABLE riders AS FROM read_csv_auto('raw/riders.csv');
CREATE TABLE customers AS FROM read_csv_auto('raw/customers.csv');
CREATE TABLE assignment AS FROM read_csv_auto('raw/experiment_assignment.csv');
CREATE TABLE costs AS FROM read_json_auto('raw/cost_sheet.json');
CREATE TABLE rates AS FROM read_csv_auto('raw/cost_rider_by_hour.csv');

-- Only legacy_pos records carry Z. Parse explicitly so session time zone cannot change bands.
CREATE TABLE normalized AS
SELECT o.* EXCLUDE(city), o.city AS raw_city, s.city, s.night_enabled,
 CASE WHEN ends_with(created_at,'Z') THEN
   strptime(created_at,'%Y-%m-%dT%H:%M:%SZ') + INTERVAL '330 minutes'
 ELSE strptime(created_at,'%Y-%m-%d %H:%M:%S') END AS placed_ist
FROM raw_orders o LEFT JOIN stores s USING(store_id);

-- The audit verifies equality on all business fields after normalization.
CREATE TABLE unique_rows AS SELECT * FROM normalized
QUALIFY row_number() OVER (PARTITION BY order_id ORDER BY src_row)=1;
CREATE TABLE real_rows AS FROM unique_rows WHERE NOT is_test;
CREATE TABLE refunds AS
SELECT regexp_replace(order_id,'-R$','') AS order_id, -sum(gmv) AS refunded
FROM real_rows WHERE status='REFUNDED' GROUP BY 1;
CREATE TABLE delivered AS
SELECT x.order_id, x.customer_id, x.store_id, x.rider_id, x.city, x.placed_ist,
 x.placed_ist::DATE AS dt, hour(x.placed_ist) AS hr,
 CASE WHEN hour(x.placed_ist)<4 THEN 'Night' ELSE 'Day' END AS band,
 1+floor((x.placed_ist::DATE-DATE '2026-09-28')/7)::INT AS wk,
 a.experiment_group AS arm, x.gmv, x.discount, x.delivery_fee, x.promo_code,
 coalesce(r.refunded,0) AS refunded, x.gmv-coalesce(r.refunded,0) AS net_gmv,
 (x.delivered_minutes<=x.promised_minutes)::INT AS on_time
FROM real_rows x LEFT JOIN refunds r USING(order_id)
LEFT JOIN assignment a USING(customer_id) WHERE x.status='DELIVERED';

-- Every enabled store pays the fixed charge each night, including nights with no orders.
CREATE TABLE calendar AS
WITH counts AS (SELECT store_id,dt,count(*) AS n FROM delivered
 WHERE wk>=1 AND band='Night' GROUP BY 1,2)
SELECT s.city,s.store_id,g.dt::DATE AS dt,coalesce(z.n,0) AS n,
 c.night_store_cost_per_store_per_night_inr AS fixed
FROM stores s CROSS JOIN costs c
CROSS JOIN generate_series(DATE '2026-09-28',(SELECT max(dt) FROM delivered),INTERVAL '1 day') g(dt)
LEFT JOIN counts z ON s.store_id=z.store_id AND g.dt=z.dt WHERE s.night_enabled;

-- cost_sheet.json explicitly defines revenue on gross GMV after discount.
CREATE TABLE launch AS
SELECT d.*, c.gross_margin_on_goods*(d.gmv-d.discount)+d.delivery_fee AS revenue,
 r.rider_cost_per_order AS rider,c.packaging_cost_per_order AS pack,
 revenue-rider-pack AS variable_cm,
 CASE WHEN band='Night' THEN k.fixed/nullif(k.n,0) ELSE 0 END AS store_cost,
 variable_cm-store_cost AS cm
FROM delivered d CROSS JOIN costs c JOIN rates r ON d.hr=r.hour
LEFT JOIN calendar k ON d.store_id=k.store_id AND d.dt=k.dt WHERE d.wk>=1;

-- Use this ledger for pooled economics. Never count a zero-volume charge as an order.
CREATE VIEW ledger AS
SELECT city,dt,store_id,band,wk,1 AS orders,gmv,discount,refunded,delivery_fee,revenue,
 rider,pack,store_cost,cm FROM launch
UNION ALL
SELECT city,dt,store_id,'Night',1+floor((dt-DATE '2026-09-28')/7)::INT,
 0,0,0,0,0,0,0,0,fixed,-fixed FROM calendar WHERE n=0;

-- Start from the randomized population. Preserve inactive users in every comparison.
CREATE TABLE users AS
WITH pre AS (SELECT customer_id,count(*) AS pre_n,sum(gmv) AS pre_gmv
 FROM delivered WHERE wk<1 GROUP BY 1),
post AS (SELECT customer_id,count(*) FILTER (band='Day') AS day_n,
 sum(cm) FILTER (band='Day') AS day_cm,
 count(*) FILTER (band='Night') AS n,sum(gmv) FILTER (band='Night') AS g,
 sum(variable_cm) FILTER (band='Night') AS v,sum(cm) FILTER (band='Night') AS m,
 sum(cm) AS total_cm FROM launch GROUP BY 1)
SELECT a.customer_id,a.experiment_group AS arm,c.city,
 DATE '2026-09-28'-c.signup_date AS tenure,
 coalesce(pre_n,0) AS pre_n,coalesce(pre_gmv,0) AS pre_gmv,
 coalesce(day_n,0) AS day_n,coalesce(day_cm,0) AS day_cm,
 coalesce(n,0) AS n,coalesce(g,0) AS g,coalesce(v,0) AS v,
 coalesce(m,0) AS m,coalesce(total_cm,0) AS total_cm
FROM assignment a JOIN customers c USING(customer_id) LEFT JOIN pre USING(customer_id)
LEFT JOIN post USING(customer_id);
