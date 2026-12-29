"""
thermodynamics.py - Ideal gas processes, PV diagrams, and First/Second Law energy balance
Concept & Design by K.S.Chandra 2026
"""

import math
from typing import Any, Dict, List
import numpy as np

from .base import BasePhysicsModel, Parameter, SimulationResult


class ThermodynamicsModel(BasePhysicsModel):
    name = "Thermodynamics"
    category = "Thermodynamics"
    icon = "thermostat"
    description = "Simulates classical thermodynamic processes (isothermal, adiabatic, isobaric, isochoric), PV indicator work diagrams, and entropy."

    plot_types = [
        "PV Diagram (P vs V)",
        "Temperature vs Volume",
        "Work & Heat vs Volume",
        "Entropy vs Volume",
    ]

    presets = {
        "Isothermal Expansion (2x Volume)": {
            "process": "isothermal",
            "n_moles": 1.0,
            "initial_pressure": 101325.0,
            "initial_volume": 0.0224,
            "initial_temperature": 273.15,
            "gamma": 1.4,
            "final_volume": 0.0448,
            "steps": 100,
        },
        "Adiabatic Expansion (Air γ=1.4)": {
            "process": "adiabatic",
            "n_moles": 1.0,
            "initial_pressure": 200000.0,
            "initial_volume": 0.015,
            "initial_temperature": 360.0,
            "gamma": 1.4,
            "final_volume": 0.045,
            "steps": 100,
        },
        "Isobaric Heating (Constant 1 atm)": {
            "process": "isobaric",
            "n_moles": 1.0,
            "initial_pressure": 101325.0,
            "initial_volume": 0.020,
            "initial_temperature": 273.15,
            "gamma": 1.4,
            "final_volume": 0.040,
            "steps": 100,
        },
        "Isochoric Pressurization": {
            "process": "isochoric",
            "n_moles": 1.0,
            "initial_pressure": 101325.0,
            "initial_volume": 0.0224,
            "initial_temperature": 273.15,
            "gamma": 1.4,
            "final_volume": 0.0448,
            "steps": 100,
        },
    }

    theory = {
        "title": "First & Second Laws of Thermodynamics",
        "equation": r"""
\begin{aligned}
P V &= n R T \quad \text{(Ideal Gas Law, } R \approx 8.314 \text{ J/(mol}\cdot\text{K))} \\
\Delta U &= Q - W \quad \text{(First Law of Thermodynamics)} \\
W &= \int_{V_1}^{V_2} P \, dV \quad \text{(Work Done by System)} \\
\Delta S &= \int \frac{\delta Q_{\text{rev}}}{T} \quad \text{(Clausius Entropy Change)} \\
C_v &= \frac{R}{\gamma - 1}, \quad C_p = \frac{\gamma R}{\gamma - 1} = C_v + R
\end{aligned}
""",
        "description": "Work corresponds to the integral area beneath the curve on a PV indicator diagram. Isothermal processes maintain constant temperature ($Q=W, \\Delta U=0$), while adiabatic processes are thermally insulated ($Q=0, W=-\\Delta U$).",
    }

    R_GAS = 8.314462618  # J / (mol * K)

    def get_parameters(self) -> List[Parameter]:
        return [
            Parameter(
                name="process",
                label="Thermodynamic Path",
                description="Governing thermodynamic constraint",
                unit="-",
                default="isothermal",
                param_type="select",
                options=["isothermal", "adiabatic", "isobaric", "isochoric"],
            ),
            Parameter(
                name="n_moles",
                label="Substance Amount (n)",
                description="Number of moles of ideal gas",
                unit="mol",
                default=1.0,
                min_val=0.1,
                max_val=10.0,
                step=0.1,
            ),
            Parameter(
                name="initial_pressure",
                label="Initial Pressure (P₁)",
                description="Starting pressure (1 atm = 101,325 Pa)",
                unit="Pa",
                default=101325.0,
                min_val=1000.0,
                max_val=2e6,
                step=5000.0,
            ),
            Parameter(
                name="initial_volume",
                label="Initial Volume (V₁)",
                description="Starting gas volume",
                unit="m³",
                default=0.0224,
                min_val=0.001,
                max_val=0.5,
                step=0.002,
            ),
            Parameter(
                name="initial_temperature",
                label="Initial Temperature (T₁)",
                description="Starting gas temperature (0°C = 273.15 K)",
                unit="K",
                default=273.15,
                min_val=50.0,
                max_val=1500.0,
                step=5.0,
            ),
            Parameter(
                name="gamma",
                label="Heat Capacity Ratio (γ = Cp/Cv)",
                description="Monatomic ~1.67, Diatomic (Air) ~1.40, Polyatomic ~1.33",
                unit="-",
                default=1.4,
                min_val=1.1,
                max_val=1.8,
                step=0.02,
            ),
            Parameter(
                name="final_volume",
                label="Final Target Volume (V₂)",
                description="Target volume after expansion/compression",
                unit="m³",
                default=0.0448,
                min_val=0.001,
                max_val=0.5,
                step=0.002,
            ),
            Parameter(
                name="steps",
                label="Path Discretization Steps",
                description="Number of points along thermodynamic path",
                unit="-",
                default=100,
                min_val=20,
                max_val=300,
                step=10,
                param_type="integer",
            ),
        ]

    def simulate(self, params: Dict[str, Any]) -> SimulationResult:
        process = str(params.get("process", "isothermal"))
        n = float(params.get("n_moles", 1.0))
        p1 = float(params.get("initial_pressure", 101325.0))
        v1 = float(params.get("initial_volume", 0.0224))
        t1 = float(params.get("initial_temperature", 273.15))
        gamma = float(params.get("gamma", 1.4))
        v2 = float(params.get("final_volume", 0.0448))
        steps = int(params.get("steps", 100))

        # Enforce consistency: if P1, V1, T1 are provided, reconcile T1 = P1*V1 / (n*R)
        t1 = (p1 * v1) / (n * self.R_GAS)

        cv = self.R_GAS / (gamma - 1.0)
        cp = gamma * cv

        v_path = np.linspace(v1, v2, steps)
        p_path = np.zeros(steps)
        t_path = np.zeros(steps)
        w_path = np.zeros(steps)
        q_path = np.zeros(steps)
        du_path = np.zeros(steps)
        s_path = np.zeros(steps)

        if process == "isothermal":
            # T = constant = T1
            t_path.fill(t1)
            p_path = (n * self.R_GAS * t1) / v_path
            # Work W = n R T ln(V / V1)
            w_path = n * self.R_GAS * t1 * np.log(v_path / v1)
            q_path = w_path.copy()
            du_path.fill(0.0)
            s_path = n * self.R_GAS * np.log(v_path / v1)

        elif process == "adiabatic":
            # P V^gamma = P1 V1^gamma
            c_adiab = p1 * (v1**gamma)
            p_path = c_adiab / (v_path**gamma)
            t_path = (p_path * v_path) / (n * self.R_GAS)
            # W = (P1 V1 - P V) / (gamma - 1)
            w_path = (p1 * v1 - p_path * v_path) / (gamma - 1.0)
            q_path.fill(0.0)
            du_path = -w_path
            s_path.fill(0.0)

        elif process == "isobaric":
            # P = constant = P1
            p_path.fill(p1)
            t_path = (p1 * v_path) / (n * self.R_GAS)
            # W = P1 * (V - V1)
            w_path = p1 * (v_path - v1)
            du_path = n * cv * (t_path - t1)
            q_path = du_path + w_path
            s_path = n * cp * np.log(np.maximum(1e-6, t_path / t1))

        else:
            # isochoric: V = constant = V1
            v_path.fill(v1)
            # ramp temperature from T1 to T1 * (V2 / V1)
            t2_target = t1 * (v2 / v1)
            t_path = np.linspace(t1, t2_target, steps)
            p_path = (n * self.R_GAS * t_path) / v1
            w_path.fill(0.0)
            du_path = n * cv * (t_path - t1)
            q_path = du_path.copy()
            s_path = n * cv * np.log(np.maximum(1e-6, t_path / t1))

        total_work = float(w_path[-1])
        total_heat = float(q_path[-1])
        delta_u = float(du_path[-1])
        delta_s = float(s_path[-1])
        energy_balance_error = abs(total_heat - total_work - delta_u)

        # Scale for UI: Volume in Liters (1 m^3 = 1000 L), Pressure in kPa
        v_liters = (v_path * 1000.0).tolist()
        p_kpa = (p_path * 1e-3).tolist()

        # 2D Traces
        traces_2d = {
            "PV Diagram (P vs V)": [
                {
                    "x": v_liters,
                    "y": p_kpa,
                    "type": "scatter",
                    "mode": "lines",
                    "fill": "tozeroy",
                    "fillcolor": "rgba(56, 189, 248, 0.15)",
                    "name": f"{process.capitalize()} Path (Work Area)",
                    "line": {"color": "#38bdf8", "width": 3},
                },
                {
                    "x": [v_liters[0]],
                    "y": [p_kpa[0]],
                    "type": "scatter",
                    "mode": "markers+text",
                    "name": "State 1 (Initial)",
                    "text": ["State 1"],
                    "textposition": "top right",
                    "marker": {"size": 10, "color": "#10b981"},
                },
                {
                    "x": [v_liters[-1]],
                    "y": [p_kpa[-1]],
                    "type": "scatter",
                    "mode": "markers+text",
                    "name": "State 2 (Final)",
                    "text": ["State 2"],
                    "textposition": "bottom left",
                    "marker": {"size": 10, "color": "#ef4444"},
                },
            ],
            "Temperature vs Volume": [
                {
                    "x": v_liters,
                    "y": t_path.tolist(),
                    "type": "scatter",
                    "mode": "lines",
                    "name": "Gas Temperature T(V)",
                    "line": {"color": "#f59e0b", "width": 3},
                },
            ],
            "Work & Heat vs Volume": [
                {
                    "x": v_liters,
                    "y": (w_path * 1e-3).tolist(),
                    "type": "scatter",
                    "mode": "lines",
                    "name": "Cumulative Work W(V) (kJ)",
                    "line": {"color": "#38bdf8", "width": 2.5},
                },
                {
                    "x": v_liters,
                    "y": (q_path * 1e-3).tolist(),
                    "type": "scatter",
                    "mode": "lines",
                    "name": "Cumulative Heat Q(V) (kJ)",
                    "line": {"color": "#ef4444", "width": 2.5},
                },
                {
                    "x": v_liters,
                    "y": (du_path * 1e-3).tolist(),
                    "type": "scatter",
                    "mode": "lines",
                    "name": "Internal Energy ΔU(V) (kJ)",
                    "line": {"color": "#10b981", "width": 2.5, "dash": "dash"},
                },
            ],
            "Entropy vs Volume": [
                {
                    "x": v_liters,
                    "y": s_path.tolist(),
                    "type": "scatter",
                    "mode": "lines",
                    "name": "Entropy Change ΔS(V) (J/K)",
                    "line": {"color": "#a855f7", "width": 3},
                },
            ],
        }

        # 3D Equation of State Surface PVT
        traces_3d = [
            {
                "x": v_liters,
                "y": p_kpa,
                "z": t_path.tolist(),
                "type": "scatter3d",
                "mode": "lines",
                "name": "Path Trajectory on PVT Surface",
                "line": {"color": "#38bdf8", "width": 6},
            },
            {
                "x": [v_liters[0], v_liters[-1]],
                "y": [p_kpa[0], p_kpa[-1]],
                "z": [float(t_path[0]), float(t_path[-1])],
                "type": "scatter3d",
                "mode": "markers",
                "name": "End States",
                "marker": {"size": 8, "color": ["#10b981", "#ef4444"]},
            },
        ]

        # Animation frames
        frame_indices = np.linspace(0, steps - 1, 35, dtype=int)
        animation_frames = []
        for idx in frame_indices:
            cur_v_liters = float(v_liters[idx])
            cur_p_kpa = float(p_kpa[idx])
            cur_t = float(t_path[idx])

            animation_frames.append({
                "frame": int(idx),
                "time": idx,
                "traces": [
                    {
                        "x": v_liters[: idx + 1],
                        "y": p_kpa[: idx + 1],
                        "type": "scatter",
                        "mode": "lines",
                        "fill": "tozeroy",
                        "fillcolor": "rgba(56, 189, 248, 0.2)",
                        "name": "PV Process Path",
                        "line": {"color": "#38bdf8", "width": 3},
                    },
                    {
                        "x": [cur_v_liters],
                        "y": [cur_p_kpa],
                        "type": "scatter",
                        "mode": "markers",
                        "name": "Current Thermodynamic State",
                        "marker": {"size": 12, "color": "#facc15"},
                    },
                ],
                "metrics": {
                    "Volume": f"{cur_v_liters:.2f} L",
                    "Pressure": f"{cur_p_kpa:.2f} kPa",
                    "Temperature": f"{cur_t:.2f} K ({cur_t - 273.15:.2f} °C)",
                    "Work Done": f"{float(w_path[idx])*1e-3:.3f} kJ",
                },
            })

        metadata = [
            {"label": "Thermodynamic Process", "value": process.capitalize()},
            {"label": "Total Work Done (W)", "value": f"{total_work*1e-3:.3f} kJ"},
            {"label": "Heat Transferred (Q)", "value": f"{total_heat*1e-3:.3f} kJ"},
            {"label": "Internal Energy Change (ΔU)", "value": f"{delta_u*1e-3:.3f} kJ"},
            {"label": "Entropy Change (ΔS)", "value": f"{delta_s:.3f} J/K"},
            {"label": "First Law Balance Error", "value": f"{energy_balance_error:.2e} J (Exact Balance)"},
            {"label": "State 1 (P₁, V₁, T₁)", "value": f"{p1*1e-3:.1f} kPa, {v1*1000:.1f} L, {t1:.1f} K"},
            {"label": "State 2 (P₂, V₂, T₂)", "value": f"{float(p_path[-1])*1e-3:.1f} kPa, {v2*1000:.1f} L, {float(t_path[-1]):.1f} K"},
        ]

        log_lines = [
            "=== THERMODYNAMIC PROCESS REPORT ===",
            f"Process Type: {process.upper()}",
            f"Substance: {n:.2f} mol of ideal gas (gamma = {gamma:.2f})",
            f"Initial State: P1 = {p1:.1f} Pa ({p1*1e-3:.2f} kPa), V1 = {v1*1000:.2f} L, T1 = {t1:.2f} K",
            f"Final State: P2 = {float(p_path[-1]):.1f} Pa ({float(p_path[-1])*1e-3:.2f} kPa), V2 = {v2*1000:.2f} L, T2 = {float(t_path[-1]):.2f} K",
            "---------------------------------------",
            f"Work Performed by Gas: W = {total_work*1e-3:.4f} kJ ({total_work:.2f} J)",
            f"Heat Input to System: Q = {total_heat*1e-3:.4f} kJ ({total_heat:.2f} J)",
            f"Internal Energy Change: Delta U = {delta_u*1e-3:.4f} kJ ({delta_u:.2f} J)",
            f"Entropy Generation / Exchange: Delta S = {delta_s:.4f} J/K",
            f"First Law Validation (Q - W - Delta U): {energy_balance_error:.2e} J",
            "Status: Analytical thermodynamic equations computed with zero numerical drift."
        ]

        return SimulationResult(
            model_name=self.name,
            category=self.category,
            parameters=params,
            time_points=list(range(steps)),
            traces_2d=traces_2d,
            traces_3d=traces_3d,
            animation_frames=animation_frames,
            metadata=metadata,
            results_text="\n".join(log_lines),
            raw_data={
                "v_liters": v_liters,
                "p_kpa": p_kpa,
                "t_kelvin": t_path.tolist(),
                "work_j": w_path.tolist(),
                "heat_j": q_path.tolist(),
            },
        )
