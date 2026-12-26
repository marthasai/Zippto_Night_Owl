"""Zippto Night Owl: run with streamlit run app.py from the repository root."""
from pathlib import Path

import streamlit as st
from streamlit.components.v1 import html

st.set_page_config(page_title="Zippto | Night Owl", page_icon="🌙", layout="wide",
                   initial_sidebar_state="collapsed")

# Let the report fill its available canvas on desktop and scroll naturally on a phone.
st.markdown("""
<style>
[data-testid="stAppViewContainer"], .stApp { background: #f0f4fa; }
[data-testid="stHeader"] { display: none !important; }
[data-testid="stMainBlockContainer"], .block-container {
    margin: 0 auto; padding: 0 !important; max-width: none;
}
[data-testid="stVerticalBlock"] { gap: 0; }
[data-testid="stElementContainer"]:has([data-testid="stMarkdown"]) {
    height: 0; min-height: 0;
}
iframe[title="st.iframe"], iframe[data-testid="stIFrame"], .stMain iframe {
    width: 100%; height: 100vh !important; height: 100dvh !important;
    border: none; display: block; background: #f0f4fa;
}
</style>
""", unsafe_allow_html=True)
report = Path(__file__).with_name("Night_Owl.html").read_text(encoding="utf-8")
html(report, height=876, scrolling=True)
