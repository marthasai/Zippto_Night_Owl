# Zippto Night Owl

**Martha Sai Kiran** · Overnight delivery in Bengaluru, Mumbai, Gurugram and Hyderabad · 28 September – 22 November 2026

[Open the report and CFO memo](https://zippto-night-owl-msk.comelyfloat64.chatgpt.site/Zippto_Report.pdf) · [Review the 12 answers](answer_table.csv) · [See the SQL](sql/02_answers.sql)

## Explore the dashboard

The Streamlit app embeds the interactive dashboard and provides a question selector with all 12 results and their DuckDB queries. The dashboard works from precomputed aggregate values. No original transactions, customer IDs, authentication tokens or database connections are needed.

- **Overview** starts at Night, with 29,343 orders and −₹21.52 contribution per order. Set Hour band to All hours to see the 173,726 post-launch deliveries.
- **Drill-down** starts with a city bar. Pick a store, or change the breakdown to inspect hours, weeks or experiment groups. Reset filters to return to the launch view.
- **Fee experiment** uses all 42,000 assigned users, including those with no night orders. The fee waiver increased night orders per user by 14.85% and cut contribution before store costs by ₹12.48 per assigned user.
- **Ask the data** answers supported questions using local rules. Try “Night margin by city”.
- **12 answers and SQL** uses fixed case results. These are independent of the interactive filter selections.

## Deploy from GitHub

Place the entire `night_owl` folder in the root of the project repository. In [Streamlit Community Cloud](https://share.streamlit.io/), select Create app, choose the repository and branch, set the main file to `night_owl/app.py`, and use Python 3.12. The dependency file sits alongside the entry point. No secrets are needed.

To run locally from the repository root, use Python 3.12 and the following commands.

```sh
python -m pip install -r night_owl/requirements.txt
python -m streamlit run night_owl/app.py
```

## Verify the results

Test Bengaluru, Night, Week 1 and Free delivery together. The expected figures are 779 orders, ₹479.93 average order value, −₹8.26 margin per order, 21.88% repeat rate and 80.74% on-time delivery.

The [model](sql/01_model.sql) and [queries](sql/02_answers.sql) reproduce the DuckDB version shown on pages 7 and 8 of the public report. To rerun them, work from this folder, place the original seven case inputs in a local `raw/` subdirectory, then run both scripts in numerical order in the same fresh DuckDB 1.4.3 session. Keep the raw inputs private. The displayed aggregate snapshot stays fixed when running the SQL separately.
