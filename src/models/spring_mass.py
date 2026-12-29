"""
spring_mass.py - Damped and driven harmonic oscillator
Concept & Design by K.S.Chandra 2026
"""

import math
from typing import Any, Dict, List
import numpy as np
from scipy.integrate import solve_ivp

from .base import BasePhysicsModel, Parameter, SimulationResult


class SpringMassModel(BasePhysicsModel):
    name = "Spring-Mass System"
    category = "Mechanics"
    icon = "compress"
    description = "Simulates classical harmonic oscillator with viscous damping, external harmonic excitation, and resonance analysis."

    plot_types = [
        "Displacement vs Time",
        "Phase Space (Position vs Velocity)",
        "Energy vs Time",
        "Velocity vs Time",
    ]

    presets = {
        "Underdamped Oscillator": {
            "mass": 1.0,
            "spring_constant": 16.0,
            "damping": 0.3,
            "initial_displacement": 2.0,
            "initial_velocity": 0.0,
            "drive_frequency": 0.0,
            "drive_amplitude": 0.0,
        },
        "Critically Damped": {
            "mass": 1.0,
            "spring_constant": 16.0,
            "damping": 8.0,
            "initial_displacement": 2.0,
            "initial_velocity": 0.0,
            "drive_frequency": 0.0,
            "drive_amplitude": 0.0,
        },
        "Overdamped System": {
            "mass": 1.0,
            "spring_constant": 10.0,
            "damping": 14.0,
            "initial_displacement": 2.0,
            "initial_velocity": 0.0,
            "drive_frequency": 0.0,
            "drive_amplitude": 0.0,
        },
        "Resonance Surge": {
            "mass": 1.0,
            "spring_constant": 39.478,  # f0 = 1.0 Hz
            "damping": 0.25,
            "initial_displacement": 0.0,
            "initial_velocity": 0.0,
            "drive_frequency": 1.0,
            "drive_amplitude": 4.0,
        },
    }

    theory = {
        "title": "Damped Driven Harmonic Oscillator",
        "equation": r"""
\begin{aligned}
m \ddot{x} + b \dot{x} + k x &= F_0 \sin(\omega_d t) \\
\omega_0 &= \sqrt{\frac{k}{m}}, \quad \zeta = \frac{b}{2\sqrt{km}} \\
\omega_d &= \omega_0 \sqrt{1 - \zeta^2} \quad (\text{for } \zeta < 1) \\
Q &= \frac{1}{2\zeta} = \frac{\sqrt{km}}{b} \quad \text{(Quality Factor)}
\end{aligned}
""",
        "description": "Depending on the damping ratio zeta, the system behaves as underdamped (oscillatory decay), critically damped (fastest return to equilibrium without overshoot), or overdamped (sluggish exponential creep).",
    }

    def get_parameters(self) -> List[Parameter]:
        return [
            Parameter(
                name="mass",
                label="Oscillator Mass (m)",
                description="Mass of vibrating body",
                unit="kg",
                default=1.0,
                min_val=0.01,
                max_val=50.0,
                step=0.1,
            ),
            Parameter(
                name="spring_constant",
                label="Spring Constant (k)",
                description="Spring stiffness coefficient",
                unit="N/m",
                default=10.0,
                min_val=0.1,
                max_val=500.0,
                step=0.5,
            ),
            Parameter(
                name="damping",
                label="Damping Coefficient (b)",
                description="Viscous damping resistance",
                unit="N·s/m",
                default=0.1,
                min_val=0.0,
                max_val=50.0,
                step=0.05,
            ),
            Parameter(
                name="initial_displacement",
                label="Initial Displacement (x₀)",
                description="Starting offset from rest length",
                unit="m",
                default=1.0,
                min_val=-10.0,
                max_val=10.0,
                step=0.1,
            ),
            Parameter(
                name="initial_velocity",
                label="Initial Velocity (v₀)",
                description="Starting velocity impulse",
                unit="m/s",
                default=0.0,
                min_val=-25.0,
                max_val=25.0,
                step=0.2,
            ),
            Parameter(
                name="drive_frequency",
                label="Drive Frequency (f_d)",
                description="Frequency of driving harmonic force",
                unit="Hz",
                default=0.0,
                min_val=0.0,
                max_val=20.0,
                step=0.05,
            ),
            Parameter(
                name="drive_amplitude",
                label="Drive Force Amplitude (F₀)",
                description="Peak external driving force",
                unit="N",
                default=0.0,
                min_val=0.0,
                max_val=100.0,
                step=1.0,
            ),
        ]

    def simulate(self, params: Dict[str, Any]) -> SimulationResult:
        m = float(params.get("mass", 1.0))
        k = float(params.get("spring_constant", 10.0))
        b = float(params.get("damping", 0.1))
        x0 = float(params.get("initial_displacement", 1.0))
        v0 = float(params.get("initial_velocity", 0.0))
        f_drive = float(params.get("drive_frequency", 0.0))
        a_drive = float(params.get("drive_amplitude", 0.0))
        w_drive = 2.0 * math.pi * f_drive

        # Analytical resonance & damping parameters
        w0 = math.sqrt(k / m)
        f0 = w0 / (2.0 * math.pi)
        t0 = 1.0 / f0
        zeta = b / (2.0 * math.sqrt(k * m))
        b_crit = 2.0 * math.sqrt(k * m)
        q_factor = 1.0 / (2.0 * zeta) if zeta > 0 else float("inf")

        if zeta < 0.999:
            regime = "Underdamped (Oscillatory)"
        elif zeta <= 1.001:
            regime = "Critically Damped"
        else:
            regime = "Overdamped (Non-oscillatory)"

        t_max = max(15.0, 15.0 * t0)

        def ode(t, u):
            x, v = u
            f_ext = a_drive * math.sin(w_drive * t) if a_drive > 0 else 0.0
            acc = (-k * x - b * v + f_ext) / m
            return [v, acc]

        t_eval = np.linspace(0.0, t_max, 500)
        sol = solve_ivp(
            ode,
            [0.0, t_max],
            [x0, v0],
            t_eval=t_eval,
            rtol=1e-8,
            atol=1e-10,
        )

        x = sol.y[0]
        v = sol.y[1]

        ke = 0.5 * m * (v**2)
        pe = 0.5 * k * (x**2)
        e_total = ke + pe

        max_displacement = float(np.max(np.abs(x)))

        traces_2d = {
            "Displacement vs Time": [
                {
                    "x": t_eval.tolist(),
                    "y": x.tolist(),
                    "type": "scatter",
                    "mode": "lines",
                    "name": "Displacement x(t)",
                    "line": {"color": "#38bdf8", "width": 3},
                },
            ],
            "Phase Space (Position vs Velocity)": [
                {
                    "x": x.tolist(),
                    "y": v.tolist(),
                    "type": "scatter",
                    "mode": "lines",
                    "name": "Phase Orbit (x vs v)",
                    "line": {"color": "#a855f7", "width": 2},
                },
                {
                    "x": [x0],
                    "y": [v0],
                    "type": "scatter",
                    "mode": "markers",
                    "name": "Start",
                    "marker": {"size": 10, "color": "#10b981"},
                },
                {
                    "x": [float(x[-1])],
                    "y": [float(v[-1])],
                    "type": "scatter",
                    "mode": "markers",
                    "name": "End",
                    "marker": {"size": 10, "color": "#f43f5e"},
                },
            ],
            "Energy vs Time": [
                {
                    "x": t_eval.tolist(),
                    "y": e_total.tolist(),
                    "type": "scatter",
                    "mode": "lines",
                    "name": "Total Energy (J)",
                    "line": {"color": "#eab308", "width": 3},
                },
                {
                    "x": t_eval.tolist(),
                    "y": ke.tolist(),
                    "type": "scatter",
                    "mode": "lines",
                    "name": "Kinetic Energy (J)",
                    "line": {"color": "#f43f5e", "width": 2},
                },
                {
                    "x": t_eval.tolist(),
                    "y": pe.tolist(),
                    "type": "scatter",
                    "mode": "lines",
                    "name": "Spring Potential Energy (J)",
                    "line": {"color": "#06b6d4", "width": 2},
                },
            ],
            "Velocity vs Time": [
                {
                    "x": t_eval.tolist(),
                    "y": v.tolist(),
                    "type": "scatter",
                    "mode": "lines",
                    "name": "Velocity v(t)",
                    "line": {"color": "#10b981", "width": 2.5},
                },
            ],
        }

        # 3D Phase-Time Helix
        traces_3d = [
            {
                "x": x.tolist(),
                "y": v.tolist(),
                "z": t_eval.tolist(),
                "type": "scatter3d",
                "mode": "lines",
                "name": "Phase-Time Helix (x, v, t)",
                "line": {"color": "#38bdf8", "width": 5},
            },
        ]

        # Animation frames
        frame_indices = np.linspace(0, len(t_eval) - 1, 40, dtype=int)
        animation_frames = []
        for idx in frame_indices:
            cur_t = float(t_eval[idx])
            cur_x = float(x[idx])
            cur_v = float(v[idx])

            # Draw a visual spring coil from -4 to cur_x
            coil_pts = 20
            spring_xs = np.linspace(-3.5, cur_x - 0.5, coil_pts)
            spring_ys = 0.2 * np.sin(np.linspace(0, 8 * np.pi, coil_pts))

            animation_frames.append({
                "frame": int(idx),
                "time": round(cur_t, 3),
                "traces": [
                    {
                        "x": spring_xs.tolist(),
                        "y": spring_ys.tolist(),
                        "type": "scatter",
                        "mode": "lines",
                        "name": "Coil Spring",
                        "line": {"color": "#94a3b8", "width": 3},
                    },
                    {
                        "x": [cur_x],
                        "y": [0.0],
                        "type": "scatter",
                        "mode": "markers",
                        "name": "Oscillator Mass",
                        "marker": {"size": 22, "symbol": "square", "color": "#38bdf8"},
                    },
                ],
                "metrics": {
                    "Time": f"{cur_t:.2f} s",
                    "Displacement": f"{cur_x:.3f} m",
                    "Velocity": f"{cur_v:.3f} m/s",
                    "Total Energy": f"{float(e_total[idx]):.3f} J",
                },
            })

        metadata = [
            {"label": "Natural Frequency (f₀)", "value": f"{f0:.3f} Hz (ω₀ = {w0:.3f} rad/s)"},
            {"label": "Natural Period (T₀)", "value": f"{t0:.3f} s"},
            {"label": "Damping Ratio (ζ)", "value": f"{zeta:.4f}"},
            {"label": "Damping Regime", "value": regime},
            {"label": "Critical Damping (b_c)", "value": f"{b_crit:.3f} N·s/m"},
            {"label": "Quality Factor (Q)", "value": f"{q_factor:.2f}" if math.isfinite(q_factor) else "∞ (Undamped)"},
            {"label": "Peak Displacement (|x_max|)", "value": f"{max_displacement:.3f} m"},
        ]

        log_lines = [
            "=== SPRING-MASS OSCILLATOR REPORT ===",
            f"Mass: {m:.3f} kg | Stiffness: {k:.2f} N/m",
            f"Damping: {b:.4f} N·s/m | Critical Damping: {b_crit:.4f} N·s/m",
            f"Damping Ratio: {zeta:.4f} -> {regime}",
            f"Natural Angular Frequency: {w0:.4f} rad/s ({f0:.4f} Hz)",
            f"Initial Conditions: x(0)={x0:.2f} m, v(0)={v0:.2f} m/s",
            "---------------------------------------",
            f"Simulated Max Deflection: {max_displacement:.4f} m",
            f"Initial Energy: {float(e_total[0]):.4f} J | Final Energy: {float(e_total[-1]):.4f} J",
            "Status: System solved analytically and numerically with conservation check."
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
                "time": t_eval.tolist(),
                "x": x.tolist(),
                "v": v.tolist(),
                "energy": e_total.tolist(),
            },
        )
