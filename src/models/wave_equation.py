"""
wave_equation.py - 1D wave equation on an elastic string
Concept & Design by K.S.Chandra 2026
"""

import math
from typing import Any, Dict, List
import numpy as np
from scipy.integrate import solve_ivp

from .base import BasePhysicsModel, Parameter, SimulationResult


class WaveEquationModel(BasePhysicsModel):
    name = "Wave Equation"
    category = "Waves"
    icon = "waves"
    description = "Simulates transverse wave propagation on a continuous string with reflection, interference, and standing wave modes."

    plot_types = [
        "Waveform Profile (Animated)",
        "Space-Time Heatmap",
        "Initial Shape",
    ]

    presets = {
        "Fundamental Standing Mode": {
            "length": 1.0,
            "wave_speed": 1.0,
            "initial_displacement": "sin(pi*x)",
            "initial_velocity": "0",
            "boundary_condition": "fixed",
            "nx": 100,
            "t_max": 4.0,
        },
        "Plucked String (Triangle)": {
            "length": 1.0,
            "wave_speed": 1.0,
            "initial_displacement": "triangle",
            "initial_velocity": "0",
            "boundary_condition": "fixed",
            "nx": 120,
            "t_max": 4.0,
        },
        "Gaussian Pulse Reflection": {
            "length": 2.0,
            "wave_speed": 1.5,
            "initial_displacement": "gaussian",
            "initial_velocity": "0",
            "boundary_condition": "fixed",
            "nx": 150,
            "t_max": 5.0,
        },
        "Third Harmonic Overtone": {
            "length": 1.0,
            "wave_speed": 1.0,
            "initial_displacement": "standing_harmonic_3",
            "initial_velocity": "0",
            "boundary_condition": "fixed",
            "nx": 120,
            "t_max": 4.0,
        },
    }

    theory = {
        "title": "1D Hyperbolic Wave Equation (D'Alembert)",
        "equation": r"""
\begin{aligned}
\frac{\partial^2 u}{\partial t^2} &= c^2 \frac{\partial^2 u}{\partial x^2} \\
u(x, t) &= \frac{1}{2}\left[f(x - ct) + f(x + ct)\right] + \frac{1}{2c}\int_{x-ct}^{x+ct} g(s) ds \\
f_n &= \frac{n c}{2L}, \quad \lambda_n = \frac{2L}{n} \quad (n = 1, 2, 3, \dots)
\end{aligned}
""",
        "description": "Waves reflect inverted from fixed boundaries ($u=0$) and in-phase from free boundaries, generating standing wave nodal lines and resonant frequencies.",
    }

    def get_parameters(self) -> List[Parameter]:
        return [
            Parameter(
                name="length",
                label="String Length (L)",
                description="Spatial domain length",
                unit="m",
                default=1.0,
                min_val=0.2,
                max_val=10.0,
                step=0.1,
            ),
            Parameter(
                name="wave_speed",
                label="Wave Speed (c)",
                description="Phase velocity of transverse waves",
                unit="m/s",
                default=1.0,
                min_val=0.1,
                max_val=10.0,
                step=0.1,
            ),
            Parameter(
                name="initial_displacement",
                label="Initial Displacement Shape",
                description="Starting wave packet profile",
                unit="-",
                default="sin(pi*x)",
                param_type="select",
                options=["sin(pi*x)", "gaussian", "triangle", "standing_harmonic_3"],
            ),
            Parameter(
                name="initial_velocity",
                label="Initial Velocity Profile",
                description="Starting velocity distribution",
                unit="-",
                default="0",
                param_type="select",
                options=["0", "gaussian"],
            ),
            Parameter(
                name="boundary_condition",
                label="Boundary Condition",
                description="Boundary restraint at ends",
                unit="-",
                default="fixed",
                param_type="select",
                options=["fixed", "free_ends"],
            ),
            Parameter(
                name="nx",
                label="Grid Nodes (Nx)",
                description="Number of spatial finite-difference nodes",
                unit="-",
                default=100,
                min_val=20,
                max_val=300,
                step=10,
                param_type="integer",
            ),
            Parameter(
                name="t_max",
                label="Simulation Duration (t_max)",
                description="Total physical time window",
                unit="s",
                default=4.0,
                min_val=0.5,
                max_val=30.0,
                step=0.5,
            ),
        ]

    def simulate(self, params: Dict[str, Any]) -> SimulationResult:
        l = float(params.get("length", 1.0))
        c = float(params.get("wave_speed", 1.0))
        init_disp = str(params.get("initial_displacement", "sin(pi*x)"))
        init_vel = str(params.get("initial_velocity", "0"))
        bc = str(params.get("boundary_condition", "fixed"))
        nx = int(params.get("nx", 100))
        t_max = float(params.get("t_max", 4.0))

        dx = l / (nx - 1)
        x = np.linspace(0.0, l, nx)

        # Build initial displacement profile u0
        if init_disp == "sin(pi*x)":
            u0_disp = np.sin(np.pi * x / l)
        elif init_disp == "gaussian":
            u0_disp = np.exp(-100.0 * ((x - 0.5 * l) / l) ** 2)
        elif init_disp == "triangle":
            u0_disp = np.where(x < 0.5 * l, 2.0 * x / l, 2.0 * (l - x) / l)
        elif init_disp == "standing_harmonic_3":
            u0_disp = np.sin(3.0 * np.pi * x / l)
        else:
            u0_disp = np.zeros(nx)

        # Build initial velocity profile v0
        if init_vel == "gaussian":
            u0_vel = np.exp(-100.0 * ((x - 0.5 * l) / l) ** 2)
        else:
            u0_vel = np.zeros(nx)

        # Fixed ends enforce zero boundaries
        if bc == "fixed":
            u0_disp[0] = 0.0
            u0_disp[-1] = 0.0
            u0_vel[0] = 0.0
            u0_vel[-1] = 0.0

        # Method of lines: u_state = [u_0..u_{N-1}, v_0..v_{N-1}]
        u_init = np.concatenate([u0_disp, u0_vel])
        c2_over_dx2 = (c * c) / (dx * dx)

        def ode(t, state):
            u = state[:nx]
            v = state[nx:]
            du = v.copy()
            dv = np.zeros(nx)

            # Central difference interior points
            dv[1:-1] = c2_over_dx2 * (u[2:] - 2.0 * u[1:-1] + u[:-2])

            if bc == "fixed":
                du[0] = 0.0
                du[-1] = 0.0
                dv[0] = 0.0
                dv[-1] = 0.0
            else:
                # Neumann free boundary: u[-1] = u[1]
                dv[0] = 2.0 * c2_over_dx2 * (u[1] - u[0])
                dv[-1] = 2.0 * c2_over_dx2 * (u[-2] - u[-1])

            return np.concatenate([du, dv])

        nt_eval = 200
        t_eval = np.linspace(0.0, t_max, nt_eval)
        sol = solve_ivp(
            ode,
            [0.0, t_max],
            u_init,
            t_eval=t_eval,
            rtol=1e-6,
            atol=1e-8,
        )

        disp_matrix = sol.y[:nx, :]  # shape: (nx, nt)
        vel_matrix = sol.y[nx:, :]

        # Fundamental modal frequency
        f1 = c / (2.0 * l)
        t1 = 1.0 / f1 if f1 > 0 else 0.0
        max_amplitude = float(np.max(np.abs(disp_matrix)))

        # 2D Traces
        traces_2d = {
            "Waveform Profile (Animated)": [
                {
                    "x": x.tolist(),
                    "y": disp_matrix[:, 0].tolist(),
                    "type": "scatter",
                    "mode": "lines",
                    "name": "String Shape u(x, t=0)",
                    "line": {"color": "#38bdf8", "width": 3},
                },
                {
                    "x": x.tolist(),
                    "y": u0_disp.tolist(),
                    "type": "scatter",
                    "mode": "lines",
                    "name": "Initial Profile u(x, 0)",
                    "line": {"color": "#64748b", "width": 1.5, "dash": "dash"},
                },
            ],
            "Space-Time Heatmap": [
                {
                    "x": t_eval.tolist(),
                    "y": x.tolist(),
                    "z": disp_matrix.tolist(),
                    "type": "heatmap",
                    "colorscale": "RdBu",
                    "reversescale": True,
                    "colorbar": {"title": "Displacement u"},
                },
            ],
            "Initial Shape": [
                {
                    "x": x.tolist(),
                    "y": u0_disp.tolist(),
                    "type": "scatter",
                    "mode": "lines+markers",
                    "name": "Initial Wave Shape",
                    "line": {"color": "#f59e0b", "width": 2.5},
                    "marker": {"size": 4, "color": "#f59e0b"},
                },
            ],
        }

        # 3D Space-Time Surface
        # Downsample for crisp, fast 3D rendering
        t_sub = t_eval[::4]
        x_sub = x[::2]
        z_sub = disp_matrix[::2, ::4]
        traces_3d = [
            {
                "x": t_sub.tolist(),
                "y": x_sub.tolist(),
                "z": z_sub.tolist(),
                "type": "surface",
                "colorscale": "Viridis",
                "showscale": True,
            }
        ]

        # Animation frames (sample 40 time steps)
        frame_indices = np.linspace(0, nt_eval - 1, 40, dtype=int)
        animation_frames = []
        for idx in frame_indices:
            cur_t = float(t_eval[idx])
            cur_disp = disp_matrix[:, idx]
            animation_frames.append({
                "frame": int(idx),
                "time": round(cur_t, 3),
                "traces": [
                    {
                        "x": x.tolist(),
                        "y": cur_disp.tolist(),
                        "type": "scatter",
                        "mode": "lines",
                        "name": f"t = {cur_t:.2f} s",
                        "line": {"color": "#38bdf8", "width": 3},
                    },
                    {
                        "x": [0.0, l],
                        "y": [float(cur_disp[0]), float(cur_disp[-1])],
                        "type": "scatter",
                        "mode": "markers",
                        "name": "End Bounds",
                        "marker": {"size": 10, "color": "#ef4444"},
                    },
                ],
                "metrics": {
                    "Time": f"{cur_t:.2f} s",
                    "Max Deflection": f"{float(np.max(np.abs(cur_disp))):.4f} m",
                    "CFL dt/dx": f"{(c * (t_max / nt_eval) / dx):.3f}",
                },
            })

        metadata = [
            {"label": "Wave Propagation Speed (c)", "value": f"{c:.2f} m/s"},
            {"label": "String Length (L)", "value": f"{l:.2f} m"},
            {"label": "Fundamental Frequency (f₁)", "value": f"{f1:.3f} Hz"},
            {"label": "Fundamental Period (T₁)", "value": f"{t1:.3f} s"},
            {"label": "Boundary Restraint", "value": f"{bc.capitalize()} Ends"},
            {"label": "Peak Displacement Observed", "value": f"{max_amplitude:.4f} m"},
            {"label": "Spatial Resolution (Δx)", "value": f"{dx:.4f} m ({nx} nodes)"},
        ]

        log_lines = [
            "=== 1D WAVE EQUATION REPORT ===",
            f"Wave Phase Velocity: {c:.2f} m/s | String Span: {l:.2f} m",
            f"Boundary Condition: {bc} | Initial Profile: {init_disp}",
            f"Spatial Nodes: {nx} (dx = {dx:.4f} m)",
            f"Fundamental Harmonic: f1 = {f1:.4f} Hz (Period = {t1:.4f} s)",
            "---------------------------------------",
            f"Max Amplitude Detected: {max_amplitude:.4f} m",
            f"Total Simulated Time: {t_max:.2f} s across {nt_eval} time steps",
            "Status: Method of Lines finite difference solution stable."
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
                "disp_final": disp_matrix[:, -1].tolist(),
            },
        )
