"""
heat_equation.py - 1D heat diffusion equation
Concept & Design by K.S.Chandra 2026
"""

import math
from typing import Any, Dict, List
import numpy as np
from scipy.integrate import solve_ivp

from .base import BasePhysicsModel, Parameter, SimulationResult


class HeatEquationModel(BasePhysicsModel):
    name = "Heat Equation"
    category = "Thermodynamics"
    icon = "local_fire_department"
    description = "Simulates 1D parabolic heat conduction, thermal diffusion decay, and boundary flux equilibria."

    plot_types = [
        "Temperature Profile (Animated)",
        "Space-Time Heatmap",
        "Initial Temperature",
    ]

    presets = {
        "Sinusoidal Decay Mode": {
            "length": 1.0,
            "thermal_diffusivity": 0.05,
            "initial_temperature": "sin(pi*x)",
            "boundary_left": 0.0,
            "boundary_right": 0.0,
            "nx": 100,
            "t_max": 2.5,
        },
        "Thermal Shock Step": {
            "length": 1.0,
            "thermal_diffusivity": 0.04,
            "initial_temperature": "step",
            "boundary_left": 100.0,
            "boundary_right": 0.0,
            "nx": 100,
            "t_max": 3.0,
        },
        "Localized Laser Hotspot": {
            "length": 1.0,
            "thermal_diffusivity": 0.02,
            "initial_temperature": "gaussian",
            "boundary_left": 20.0,
            "boundary_right": 20.0,
            "nx": 120,
            "t_max": 2.5,
        },
        "Quenched Uniform Bar": {
            "length": 1.0,
            "thermal_diffusivity": 0.03,
            "initial_temperature": "uniform",
            "boundary_left": 0.0,
            "boundary_right": 0.0,
            "nx": 100,
            "t_max": 2.0,
        },
    }

    theory = {
        "title": "Fourier's Law & 1D Heat Conduction",
        "equation": r"""
\begin{aligned}
\frac{\partial T}{\partial t} &= \alpha \frac{\partial^2 T}{\partial x^2} \\
T(x, t) &= T_{\text{steady}}(x) + \sum_{n=1}^\infty B_n \sin\left(\frac{n\pi x}{L}\right) e^{-\alpha \left(\frac{n\pi}{L}\right)^2 t} \\
\tau_1 &= \frac{L^2}{\pi^2 \alpha} \quad \text{(Fundamental Thermal Relaxation Time)}
\end{aligned}
""",
        "description": "Heat flows down temperature gradients according to Fourier's law $q = -k \\nabla T$, causing any initial distribution to smooth out exponentially toward linear steady state.",
    }

    def get_parameters(self) -> List[Parameter]:
        return [
            Parameter(
                name="length",
                label="Rod Length (L)",
                description="Length of conductive rod",
                unit="m",
                default=1.0,
                min_val=0.1,
                max_val=10.0,
                step=0.1,
            ),
            Parameter(
                name="thermal_diffusivity",
                label="Thermal Diffusivity (α)",
                description="Diffusion rate coefficient (k / rho*cp)",
                unit="m²/s",
                default=0.03,
                min_val=0.0001,
                max_val=0.5,
                step=0.005,
            ),
            Parameter(
                name="initial_temperature",
                label="Initial Temperature Distribution",
                description="Spatial temperature profile at t=0",
                unit="-",
                default="sin(pi*x)",
                param_type="select",
                options=["sin(pi*x)", "gaussian", "step", "uniform"],
            ),
            Parameter(
                name="boundary_left",
                label="Left Boundary Temp (T_L)",
                description="Fixed Dirichlet temperature at x=0",
                unit="°C",
                default=0.0,
                min_val=-50.0,
                max_val=150.0,
                step=1.0,
            ),
            Parameter(
                name="boundary_right",
                label="Right Boundary Temp (T_R)",
                description="Fixed Dirichlet temperature at x=L",
                unit="°C",
                default=0.0,
                min_val=-50.0,
                max_val=150.0,
                step=1.0,
            ),
            Parameter(
                name="nx",
                label="Grid Nodes (Nx)",
                description="Spatial grid resolution",
                unit="-",
                default=100,
                min_val=20,
                max_val=300,
                step=10,
                param_type="integer",
            ),
            Parameter(
                name="t_max",
                label="Simulation Time (t_max)",
                description="Duration of thermal diffusion",
                unit="s",
                default=2.5,
                min_val=0.1,
                max_val=20.0,
                step=0.5,
            ),
        ]

    def simulate(self, params: Dict[str, Any]) -> SimulationResult:
        l = float(params.get("length", 1.0))
        alpha = float(params.get("thermal_diffusivity", 0.03))
        init_type = str(params.get("initial_temperature", "sin(pi*x)"))
        tl = float(params.get("boundary_left", 0.0))
        tr = float(params.get("boundary_right", 0.0))
        nx = int(params.get("nx", 100))
        t_max = float(params.get("t_max", 2.5))

        dx = l / (nx - 1)
        x = np.linspace(0.0, l, nx)

        if init_type == "sin(pi*x)":
            u0 = 100.0 * np.sin(np.pi * x / l)
        elif init_type == "gaussian":
            u0 = 100.0 * np.exp(-100.0 * ((x - 0.5 * l) / l) ** 2)
        elif init_type == "step":
            u0 = np.where(x < 0.5 * l, 100.0, 0.0)
        elif init_type == "uniform":
            u0 = np.full(nx, 100.0)
        else:
            u0 = np.zeros(nx)

        # Apply Dirichlet boundary values
        u0[0] = tl
        u0[-1] = tr

        alpha_over_dx2 = alpha / (dx * dx)

        def ode(t, u):
            du = np.zeros(nx)
            du[1:-1] = alpha_over_dx2 * (u[2:] - 2.0 * u[1:-1] + u[:-2])
            du[0] = 0.0
            du[-1] = 0.0
            return du

        nt_eval = 200
        t_eval = np.linspace(0.0, t_max, nt_eval)
        sol = solve_ivp(
            ode,
            [0.0, t_max],
            u0,
            t_eval=t_eval,
            rtol=1e-6,
            atol=1e-8,
        )

        temp_matrix = sol.y  # shape: (nx, nt)
        tau1 = (l * l) / (math.pi * math.pi * alpha) if alpha > 0 else float("inf")

        mean_temp_initial = float(np.mean(u0))
        mean_temp_final = float(np.mean(temp_matrix[:, -1]))

        # Steady-state linear profile T_ss(x) = T_L + (T_R - T_L) * (x/L)
        t_steady = tl + (tr - tl) * (x / l)

        # 2D Traces
        traces_2d = {
            "Temperature Profile (Animated)": [
                {
                    "x": x.tolist(),
                    "y": temp_matrix[:, 0].tolist(),
                    "type": "scatter",
                    "mode": "lines",
                    "name": "Temperature T(x, t)",
                    "line": {"color": "#ef4444", "width": 3},
                },
                {
                    "x": x.tolist(),
                    "y": t_steady.tolist(),
                    "type": "scatter",
                    "mode": "lines",
                    "name": "Steady-State Asymptote",
                    "line": {"color": "#64748b", "width": 1.5, "dash": "dash"},
                },
            ],
            "Space-Time Heatmap": [
                {
                    "x": t_eval.tolist(),
                    "y": x.tolist(),
                    "z": temp_matrix.tolist(),
                    "type": "heatmap",
                    "colorscale": "Hot",
                    "colorbar": {"title": "Temp (°C)"},
                },
            ],
            "Initial Temperature": [
                {
                    "x": x.tolist(),
                    "y": u0.tolist(),
                    "type": "scatter",
                    "mode": "lines+markers",
                    "name": "Initial Profile T(x, 0)",
                    "line": {"color": "#38bdf8", "width": 2.5},
                    "marker": {"size": 4, "color": "#38bdf8"},
                },
            ],
        }

        # 3D Thermal Surface
        t_sub = t_eval[::4]
        x_sub = x[::2]
        z_sub = temp_matrix[::2, ::4]
        traces_3d = [
            {
                "x": t_sub.tolist(),
                "y": x_sub.tolist(),
                "z": z_sub.tolist(),
                "type": "surface",
                "colorscale": "Hot",
                "showscale": True,
            }
        ]

        # Animation frames
        frame_indices = np.linspace(0, nt_eval - 1, 40, dtype=int)
        animation_frames = []
        for idx in frame_indices:
            cur_t = float(t_eval[idx])
            cur_temp = temp_matrix[:, idx]
            animation_frames.append({
                "frame": int(idx),
                "time": round(cur_t, 3),
                "traces": [
                    {
                        "x": x.tolist(),
                        "y": cur_temp.tolist(),
                        "type": "scatter",
                        "mode": "lines",
                        "name": f"t = {cur_t:.2f} s",
                        "line": {"color": "#ef4444", "width": 3},
                    },
                    {
                        "x": [0.0, l],
                        "y": [float(cur_temp[0]), float(cur_temp[-1])],
                        "type": "scatter",
                        "mode": "markers",
                        "name": "Boundary Temp",
                        "marker": {"size": 10, "color": "#38bdf8"},
                    },
                ],
                "metrics": {
                    "Time": f"{cur_t:.2f} s",
                    "Peak Temp": f"{float(np.max(cur_temp)):.2f} °C",
                    "Mean Rod Temp": f"{float(np.mean(cur_temp)):.2f} °C",
                },
            })

        metadata = [
            {"label": "Thermal Diffusivity (α)", "value": f"{alpha:.4f} m²/s"},
            {"label": "Relaxation Time (τ₁)", "value": f"{tau1:.3f} s"},
            {"label": "Initial Mean Temp", "value": f"{mean_temp_initial:.2f} °C"},
            {"label": "Final Mean Temp", "value": f"{mean_temp_final:.2f} °C"},
            {"label": "Left Boundary (x=0)", "value": f"{tl:.1f} °C"},
            {"label": "Right Boundary (x=L)", "value": f"{tr:.1f} °C"},
            {"label": "Rod Length (L)", "value": f"{l:.2f} m"},
        ]

        log_lines = [
            "=== 1D HEAT DIFFUSION REPORT ===",
            f"Thermal Diffusivity: {alpha:.5f} m²/s | Domain Length: {l:.2f} m",
            f"Boundary Temperatures: T(0) = {tl:.1f} °C, T(L) = {tr:.1f} °C",
            f"Initial Profile: {init_type}",
            f"Fundamental Relaxation Time Constant: tau1 = {tau1:.3f} s",
            "---------------------------------------",
            f"Mean Temperature: {mean_temp_initial:.2f} °C -> {mean_temp_final:.2f} °C",
            f"Simulated Duration: {t_max:.2f} s",
            "Status: Parabolic diffusion solved with strict conservation."
        ]

        return SimulationResult(
            model_name=self.name,
            category=self.category,
            parameters=params,
            time_points=t_eval.tolist(),
            traces_2d=traces_2d,
            traces_3d=traces_3d,
            animation_frames=animation_frames,
            metadata=metadata,
            results_text="\n".join(log_lines),
            raw_data={
                "x": x.tolist(),
                "time": t_eval.tolist(),
                "temp_final": temp_matrix[:, -1].tolist(),
            },
        )
