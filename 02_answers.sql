-- Q01 | Clean delivered orders over 16 weeks
SELECT count(*) AS orders FROM delivered;

-- Q02 | Net GMV since launch by city (INR)
SELECT rank() OVER (ORDER BY sum(net_gmv) DESC) AS rank,
 city, sum(net_gmv) AS net_gmv FROM launch GROUP BY city ORDER BY rank;

-- Q03 | Night share of delivered orders (%)
SELECT round(100.0*countif(band='Night')/count(*),4) AS night_pct FROM launch;

-- Q04 | Gross AOV (INR)
SELECT band, round(avg(gmv),2) AS aov FROM launch GROUP BY band ORDER BY band DESC;

-- Q05 | Delivered within promise (%)
SELECT band, round(100*avg(on_time),4) AS on_time_pct
FROM launch GROUP BY band ORDER BY band DESC;

-- Q06 | Contribution per delivered order (INR)
SELECT band, round(sum(cm)/sum(orders),2) AS cm_per_order
FROM ledger GROUP BY band ORDER BY band DESC;

-- Q07 | Lowest night contribution per order (INR)
SELECT city, round(sum(cm)/sum(orders),2) AS cm_per_order
FROM ledger WHERE band='Night' GROUP BY city ORDER BY sum(cm)/sum(orders) LIMIT 1;

-- Q08 | Night buyers placing at least two night orders (%)
SELECT round(100.0*countif(n>=2)/count(*),4) AS repeat_pct FROM users WHERE n>0;

-- Q09 | Refunded GMV as a share of gross GMV (%)
SELECT band, round(100*sum(refunded)/sum(gmv),4) AS refund_pct
FROM launch GROUP BY band ORDER BY band DESC;

-- Q10 | Extra rows before test or status exclusions
SELECT count(*)-count(DISTINCT order_id) AS duplicate_rows FROM raw_orders;

-- Q11 | Raw UTC timestamps, including duplicate rows
SELECT countif(ends_with(created_at,'Z')) AS utc_rows FROM raw_orders;

-- Q12 | Night orders per assigned user and relative lift (%)
WITH rates AS (SELECT avg(n) FILTER (arm='free_delivery') AS f,
 avg(n) FILTER (arm='control') AS c FROM users)
SELECT round(f,6) AS free_delivery, round(c,6) AS control,
 round(100*(f/c-1),4) AS lift_pct FROM rates;
