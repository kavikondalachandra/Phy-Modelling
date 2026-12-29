"""
streamlit_app.py - Alternative Streamlit Scientific Dashboard for Physics Modelling
Concept & Design by K.S.Chandra 2026
"""

import json
import streamlit as st
import plotly.graph_objects as go
from src.engine import ENGINE

st.set_page_config(
    page_title="Physics Modelling Lab | K.S.Chandra",
    page_icon="⚛️",
    layout="wide",
    initial_sidebar_state="expanded",
)

# Custom Styling
st.markdown("""
<style>
    .main-header {
        font-size: 1.8rem;
        font-weight: 800;
        background: linear-gradient(90deg, #38bdf8, #818cf8);
        -webkit-background-clip: text;
        -webkit-text-fill-color: transparent;
        margin-bottom: 0.2rem;
    }
    .sub-header {
        font-size: 0.85rem;
        color: #94a3b8;
        margin-bottom: 1.5rem;
    }
    .metric-card {
        background: rgba(30, 41, 59, 0.4);
        border: 1px solid rgba(56, 189, 248, 0.2);
        padding: 0.75rem 1rem;
        border-radius: 0.5rem;
        margin-bottom: 0.5rem;
    }
</style>
""", unsafe_allow_html=True)

st.sidebar.markdown('<div class="main-header">Physics Lab</div>', unsafe_allow_html=True)
st.sidebar.markdown('<div class="sub-header">Concept & Design by K.S.Chandra 2026<br><a href="mailto:kavikondalaschandra@gmail.com" style="color:#38bdf8;text-decoration:none;">kavikondalaschandra@gmail.com</a></div>', unsafe_allow_html=True)

# Domain Filter
cat_options = ["All"] + list(ENGINE.get_categories()["categories"])
selected_category = st.sidebar.selectbox("Physics Domain", cat_options)

all_models = ENGINE.get_categories()["all_models"]
if selected_category != "All":
    filtered_models = [m["name"] for m in all_models if m["category"] == selected_category]
else:
    filtered_models = [m["name"] for m in all_models]

selected_model_name = st.sidebar.selectbox("Select Model", filtered_models)
model_info = ENGINE.get_model_info(selected_model_name)

# Presets Dropdown
presets = model_info.get("presets", {})
preset_names = ["-- Custom Parameters --"] + list(presets.keys())
selected_preset = st.sidebar.selectbox("Presets", preset_names)

# Build Parameters
params_input = {}
preset_values = presets.get(selected_preset, {}) if selected_preset != "-- Custom Parameters --" else {}

st.sidebar.markdown("### Parameters")
for p in model_info["parameters"]:
    name = p["name"]
    label = f"{p['label']} ({p['unit']})" if p['unit'] else p['label']
    default_val = preset_values.get(name, p["default"])

    if p["param_type"] == "select":
        idx = p["options"].index(str(default_val)) if str(default_val) in p["options"] else 0
        params_input[name] = st.sidebar.selectbox(label, p["options"], index=idx, key=f"param_{name}")
    elif p["param_type"] == "integer":
        min_v = int(p["min"]) if p["min"] is not None else 0
        max_v = int(p["max"]) if p["max"] is not None else 500
        step_v = int(p["step"]) if p["step"] is not None else 1
        params_input[name] = st.sidebar.slider(label, min_value=min_v, max_value=max_v, value=int(default_val), step=step_v, key=f"param_{name}")
    else:
        min_v = float(p["min"]) if p["min"] is not None else 0.0
        max_v = float(p["max"]) if p["max"] is not None else float(default_val * 2 or 100.0)
        step_v = float(p["step"]) if p["step"] is not None else 0.1
        params_input[name] = st.sidebar.slider(label, min_value=min_v, max_value=max_v, value=float(default_val), step=step_v, key=f"param_{name}")

# Plot View selector
plot_views = model_info["plot_types"]
selected_plot_view = st.sidebar.selectbox("Plot View", plot_views)

# Run Simulation
try:
    sim_data = ENGINE.run_simulation(
        name=selected_model_name,
        params=params_input,
        plot_type=selected_plot_view,
        dark_mode=True,
    )
except Exception as e:
    st.error(f"Simulation execution error: {e}")
    st.stop()

# Header in Main Area
col_title, col_status = st.columns([3, 1])
with col_title:
    st.markdown(f"## {model_info['name']}")
    st.markdown(f"*{model_info['description']}*")
with col_status:
    st.success(f"Category: {model_info['category']}")

# Tabs
tab_2d, tab_3d, tab_theory, tab_diagnostics = st.tabs(["📊 2D Analysis", "🌐 3D Spatial & Vector Field", "📖 Theory & Formulas", "📋 Diagnostic Log"])

with tab_2d:
    fig_2d = go.Figure(data=sim_data["traces"], layout=sim_data["layout"])
    fig_2d.update_layout(height=540)
    st.plotly_chart(fig_2d, use_container_width=True)

with tab_3d:
    fig_3d = go.Figure(data=sim_data["traces_3d"], layout=sim_data["layout_3d"])
    fig_3d.update_layout(height=540)
    st.plotly_chart(fig_3d, use_container_width=True)

with tab_theory:
    theory = model_info.get("theory", {})
    st.markdown(f"### {theory.get('title', 'Mathematical Formulation')}")
    st.latex(theory.get("equation", ""))
    st.markdown(theory.get("description", ""))

with tab_diagnostics:
    col_m, col_l = st.columns([1, 2])
    with col_m:
        st.markdown("#### Key Calculated Metrics")
        for m in sim_data["metadata"]:
            st.metric(label=m["label"], value=m["value"])
    with col_l:
        st.markdown("#### Numerical Log & Status")
        st.code(sim_data["results_text"], language="text")

# Sidebar Export buttons
st.sidebar.markdown("---")
json_str = ENGINE.export_json(selected_model_name, params_input)
csv_str = ENGINE.export_csv(selected_model_name, params_input)

col_d1, col_d2 = st.sidebar.columns(2)
with col_d1:
    st.download_button(
        label="Download JSON",
        data=json_str,
        file_name=f"physics_{selected_model_name.lower().replace(' ', '_')}.json",
        mime="application/json",
    )
with col_d2:
    st.download_button(
        label="Download CSV",
        data=csv_str,
        file_name=f"physics_{selected_model_name.lower().replace(' ', '_')}.csv",
        mime="text/csv",
    )

with st.sidebar.expander("📚 Citations, References & Contact"):
    st.markdown("""
    **Concept & Design**: K.S.Chandra 2026  
    **Email**: [kavikondalaschandra@gmail.com](mailto:kavikondalaschandra@gmail.com) *(for further communication)*
    
    **Foundational Literature & Sources**:
    - **Classical Mechanics**: Goldstein, Poole & Safko (2002); Taylor (2005); Strogatz (2018).
    - **Celestial Mechanics**: Bate, Mueller & White (1971); Curtis (2020); Battin (1999).
    - **Electromagnetism**: Griffiths (2017); Jackson (1999).
    - **Partial Differential Equations**: Haberman (2013); Strauss (2007).
    - **Fluid Dynamics**: Ghia et al. (1982); Kundu, Cohen & Dowling (2015).
    - **Quantum Mechanics**: Griffiths & Schroeter (2018); Shankar (2011).
    - **Thermodynamics**: Callen (1985); Fermi (1956).
    - **Numerics**: Virtanen et al. (2020) *SciPy 1.0*; Harris et al. (2020) *NumPy*.
    """)
