"""Public Zippto case dashboard with a reproducible SQL reference."""
from pathlib import Path
import csv
import streamlit as st
from streamlit.components.v1 import html

ROOT = Path(__file__).resolve().parent
PUBLIC_PDF = "https://zippto-night-owl-msk.comelyfloat64.chatgpt.site/Zippto_Report.pdf"
st.set_page_config(
    page_title="Zippto | Night Owl", page_icon="🌙", layout="wide",
    initial_sidebar_state="collapsed",
)
st.markdown(
    """<style>
    .block-container {padding: 3.6rem 1rem 2rem; max-width: 1500px}
    @media(max-width: 720px) {.block-container {padding-inline: .3rem}}
    </style>""",
    unsafe_allow_html=True,
)
overview, reference = st.tabs(["Interactive dashboard", "12 answers and SQL"])
with overview:
    # The HTML component accepts no user code and contains aggregates only.
    page = (ROOT / "Night_Owl.html").read_text(encoding="utf-8")
    html(page, height=1350, scrolling=True)
with reference:
    st.subheader("Zippto Night Owl  ·  Business questions")
    st.caption("These results use the full case window for each question and stay fixed when dashboard filters change.")
    with (ROOT / "answer_table.csv").open(encoding="utf-8-sig", newline="") as f:
        rows = list(csv.DictReader(f))
    pick = st.selectbox("Business question", options=[
        f"Q{int(r['question']):02d}   {r['metric']}" for r in rows
    ])
    row = next(r for r in rows if pick.startswith(f"Q{int(r['question']):02d} "))
    st.write(row["answer"])
    st.code(row["query"], language="sql")
    st.caption("Run sql/01_model.sql in DuckDB first, then use these queries in the same session.")
    st.link_button("Read the eight-page report and CFO memo", PUBLIC_PDF)
    st.download_button("Download all answers with SQL", (ROOT / "answer_table.csv").read_bytes(),
                       file_name="Zippto_Answers.csv", mime="text/csv")
