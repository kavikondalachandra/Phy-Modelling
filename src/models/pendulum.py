"""
pendulum.py - Simple, compound, damped, and driven non-linear pendulum
Concept & Design by K.S.Chandra 2026
"""

import math
from typing import Any, Dict, List
import numpy as np
from scipy.integrate import solve_ivp

from .base import BasePhysicsModel, Parameter, SimulationResult


class PendulumModel(BasePhysicsModel):
    name = "Pendulum"
    category = "Mechanics"
    icon = "straighten"
    description = "Simulates exact non-linear pendulum dynamics, phase portraits, driving resonance, and damping dissipation."

    plot_types = [
        "Angle vs Time",
        "Phase Space (Angle vs Velocity)",
        "Energy vs Time",
        "Angular Velocity vs Time",
        "Physical Bob Trajectory (X vs Y)",
    ]

    presets = {
        "Small Angle Harmonic (10°)": {
            "length": 1.0,
            "mass": 1.0,
            "initial_angle": 10.0,
            "initial_angular_velocity": 0.0,
            "gravity": 9.81,
            "damping": 0.0,
            "drive_frequency": 0.0,
            "drive_amplitude": 0.0,
        },
        "Large Angle Non-linear (120°)": {
            "length": 1.0,
            "mass": 1.0,
            "initial_angle": 120.0,
            "initial_angular_velocity": 0.0,
            "gravity": 9.81,
            "damping": 0.05,
            "drive_frequency": 0.0,
            "drive_amplitude": 0.0,
        },
        "Resonant Driven Oscillator": {
            "length": 1.0,
            "mass": 1.0,
            "initial_angle": 0.0,
            "initial_angular_velocity": 0.0,
            "gravity": 9.81,
            "damping": 0.25,
            "drive_frequency": 0.5,
            "drive_amplitude": 1.8,
        },
        "Near-Separatrix (179° Inverted)": {
            "length": 1.0,
            "mass": 1.0,
            "initial_angle": 179.0,
            "initial_angular_velocity": 0.0,
            "gravity": 9.81,
            "damping": 0.0,
            "drive_frequency": 0.0,
            "drive_amplitude": 0.0,
        },
        "Damped Transient Decay": {
            "length": 1.0,
            "mass": 1.0,
            "initial_angle": 90.0,
            "initial_angular_velocity": 0.0,
            "gravity": 9.81,
            "damping": 0.4,
            "drive_frequency": 0.0,
            "drive_amplitude": 0.0,
        },
    }

    theory = {
        "title": "Non-linear Pendulum Equation of Motion",
        "equation": r"""
\begin{aligned}
\ddot{\theta} + \frac{b}{m L^2}\dot{\theta} + \frac{g}{L}\sin\theta &= \frac{\tau_0 \sin(\omega_d t)}{m L^2} \\
T_0 &= 2\pi \sqrt{\frac{L}{g}} \quad \text{(Small Angle Limit)} \\
T &\approx T_0 \left(1 + \frac{1}{16}\theta_0^2 + \frac{11}{3072}\theta_0^4 + \dots\right) \\
E_{\text{total}} &= \frac{1}{2}m L^2 \dot{\theta}^2 + m g L (1 - \cos\theta)
\end{aligned}
""",
        "description": "While small oscillations reproduce simple harmonic motion, large angles lengthen the oscillation period significantly and lead to rich nonlinear phase space orbits and chaos under periodic drive.",
    }

    def get_parameters(self) -> List[Parameter]:
        return [
            Parameter(
                name="length",
                label="Pendulum Length (L)",
                description="Suspension arm length",
                unit="m",
                default=1.0,
                min_val=0.1,
                max_val=10.0,
                step=0.1,
            ),
            Parameter(
                name="mass",
                label="Bob Mass (m)",
                description="Concentrated mass at the tip",
                unit="kg",
                default=1.0,
                min_val=0.01,
                max_val=50.0,
                step=0.1,
            ),
            Parameter(
                name="initial_angle",
                label="Initial Angle (θ₀)",
                description="Starting deflection from bottom equilibrium",
                unit="°",
                default=30.0,
                min_val=-180.0,
                max_val=180.0,
                step=1.0,
            ),
            Parameter(
                name="initial_angular_velocity",
                label="Initial Velocity (ω₀)",
                description="Starting angular velocity",
                unit="rad/s",
                default=0.0,
                min_val=-50.0,
                max_val=50.0,
                step=0.5,
            ),
            Parameter(
                name="gravity",
                label="Gravitational Accel (g)",
                description="Local gravity",
                unit="m/s²",
                default=9.81,
                min_val=0.1,
                max_val=25.0,
                step=0.1,
            ),
            Parameter(
                name="damping",
                label="Viscous Damping (b)",
                description="Damping torque coefficient",
                unit="N·m·s/rad",
                default=0.05,
                min_val=0.0,
                max_val=5.0,
                step=0.01,
            ),
            Parameter(
                name="drive_frequency",
                label="Drive Frequency (f_d)",
                description="Periodic driving torque frequency",
                unit="Hz",
                default=0.0,
                min_val=0.0,
                max_val=10.0,
                step=0.05,
            ),
            Parameter(
                name="drive_amplitude",
                label="Drive Amplitude (τ₀)",
                description="Peak driving torque",
                unit="N·m",
                default=0.0,
                min_val=0.0,
                max_val=50.0,
                step=0.5,
            ),
        ]

    def simulate(self, params: Dict[str, Any]) -> SimulationResult:
        l = float(params.get("length", 1.0))
        m = float(params.get("mass", 1.0))
        theta0_deg = float(params.get("initial_angle", 30.0))
        theta0 = math.radians(theta0_deg)
        omega0 = float(params.get("initial_angular_velocity", 0.0))
        g = float(params.get("gravity", 9.81))
        b = float(params.get("damping", 0.05))
        f_drive = float(params.get("drive_frequency", 0.0))
        a_drive = float(params.get("drive_amplitude", 0.0))
        w_drive = 2.0 * math.pi * f_drive

        # Natural small-angle period
        t0 = 2.0 * math.pi * math.sqrt(l / g) if g > 0 else 5.0
        t_max = max(15.0, 15.0 * t0)

        # Non-linear ODE: u = [theta, omega]
        # theta_dot = omega
        # omega_dot = - (b / (m*l^2))*omega - (g/l)*sin(theta) + tau_drive / (m*l^2)
        inertia = m * l * l

        def ode(t, u):
            th, om = u
            tau = a_drive * math.sin(w_drive * t) if a_drive > 0 else 0.0
            acc = -(b / inertia) * om - (g / l) * math.sin(th) + (tau / inertia)
            return [om, acc]

        t_eval = np.linspace(0.0, t_max, 500)
        sol = solve_ivp(
            ode,
            [0.0, t_max],
            [theta0, omega0],
            t_eval=t_eval,
            rtol=1e-8,
            atol=1e-10,
        )

        theta = sol.y[0]
        omega = sol.y[1]
        theta_deg = np.degrees(theta)

        # Energies
        ke = 0.5 * inertia * (omega**2)
        pe = m * g * l * (1.0 - np.cos(theta))
        e_total = ke + pe

        # Physical Cartesian position of bob
        # Origin at pivot (0, 0)
        bob_x = l * np.sin(theta)
        bob_y = -l * np.cos(theta)

        # Estimate period by peak detection
        from scipy.signal import find_peaks
        peaks, _ = find_peaks(theta_deg, distance=10)
        if len(peaks) >= 2:
            peak_times = t_eval[peaks]
            sim_period = float(np.mean(np.diff(peak_times)))
        else:
            sim_period = t0

        max_deflection = float(np.max(np.abs(theta_deg)))
        e_initial = float(e_total[0])
        e_final = float(e_total[-1])

        # 2D Traces
        traces_2d = {
            "Angle vs Time": [
                {
                    "x": t_eval.tolist(),
                    "y": theta_deg.tolist(),
                    "type": "scatter",
                    "mode": "lines",
                    "name": "Deflection Angle θ(t)",
                    "line": {"color": "#38bdf8", "width": 3},
                },
            ],
            "Phase Space (Angle vs Velocity)": [
                {
                    "x": theta_deg.tolist(),
                    "y": omega.tolist(),
                    "type": "scatter",
                    "mode": "lines",
                    "name": "Phase Portrait (θ vs ω)",
                    "line": {"color": "#a855f7", "width": 2},
                },
                {
                    "x": [theta0_deg],
                    "y": [omega0],
                    "type": "scatter",
                    "mode": "markers",
                    "name": "Start State",
                    "marker": {"size": 10, "color": "#10b981"},
                },
                {
                    "x": [float(theta_deg[-1])],
                    "y": [float(omega[-1])],
                    "type": "scatter",
                    "mode": "markers",
                    "name": "End State",
                    "marker": {"size": 10, "color": "#f43f5e"},
                },
            ],
            "Energy vs Time": [
                {
                    "x": t_eval.tolist(),
                    "y": e_total.tolist(),
                    "type": "scatter",
                    "mode": "lines",
                    "name": "Total Mechanical Energy (J)",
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
                    "name": "Potential Energy (J)",
                    "line": {"color": "#06b6d4", "width": 2},
                },
            ],
            "Angular Velocity vs Time": [
                {
                    "x": t_eval.tolist(),
                    "y": omega.tolist(),
                    "type": "scatter",
                    "mode": "lines",
                    "name": "Angular Velocity ω(t)",
                    "line": {"color": "#ec4899", "width": 2.5},
                },
            ],
            "Physical Bob Trajectory (X vs Y)": [
                {
                    "x": bob_x.tolist(),
                    "y": bob_y.tolist(),
                    "type": "scatter",
                    "mode": "lines",
                    "name": "Bob Motion Arc",
                    "line": {"color": "#10b981", "width": 2.5},
                },
                {
                    "x": [0.0],
                    "y": [0.0],
                    "type": "scatter",
                    "mode": "markers",
                    "name": "Fixed Pivot",
                    "marker": {"size": 12, "color": "#f8fafc", "symbol": "cross"},
                },
            ],
        }

        # 3D Phase-Time Orbit: [theta, omega, time]
        traces_3d = [
            {
                "x": theta_deg.tolist(),
                "y": omega.tolist(),
                "z": t_eval.tolist(),
                "type": "scatter3d",
                "mode": "lines",
                "name": "Phase-Time Orbit (θ, ω, t)",
                "line": {"color": "#a855f7", "width": 5},
            },
            {
                "x": [theta0_deg],
                "y": [omega0],
                "z": [0.0],
                "type": "scatter3d",
                "mode": "markers",
                "name": "Initial State",
                "marker": {"size": 8, "color": "#10b981"},
            },
        ]

        # Animation frames (sample 40 time steps)
        frame_indices = np.linspace(0, len(t_eval) - 1, 40, dtype=int)
        animation_frames = []
        for idx in frame_indices:
            cur_t = float(t_eval[idx])
            cur_th = float(theta_deg[idx])
            cur_bx = float(bob_x[idx])
            cur_by = float(bob_y[idx])
            cur_om = float(omega[idx])
            animation_frames.append({
                "frame": int(idx),
                "time": round(cur_t, 3),
                "traces": [
                    {
                        "x": [0.0, cur_bx],
                        "y": [0.0, cur_by],
                        "type": "scatter",
                        "mode": "lines+markers",
                        "name": "Pendulum Arm",
                        "line": {"color": "#e2e8f0", "width": 4},
                        "marker": {"size": [8, 16], "color": ["#f8fafc", "#38bdf8"]},
                    },
                    {
                        "x": bob_x[: idx + 1].tolist(),
                        "y": bob_y[: idx + 1].tolist(),
                        "type": "scatter",
                        "mode": "lines",
                        "name": "Bob Trace",
                        "line": {"color": "rgba(56, 189, 248, 0.35)", "width": 2},
                    },
                ],
                "metrics": {
                    "Time": f"{cur_t:.2f} s",
                    "Angle": f"{cur_th:.1f}°",
                    "Angular Speed": f"{cur_om:.2f} rad/s",
                    "Total Energy": f"{float(e_total[idx]):.3f} J",
                },
            })

        metadata = [
            {"label": "Small-Angle Period (T₀)", "value": f"{t0:.3f} s"},
            {"label": "Observed Period (T)", "value": f"{sim_period:.3f} s"},
            {"label": "Period Lengthening Factor", "value": f"{sim_period / t0:.3f}x" if t0 > 0 else "1.0"},
            {"label": "Natural Frequency (f₀)", "value": f"{1.0/t0:.3f} Hz" if t0 > 0 else "0.0 Hz"},
            {"label": "Maximum Deflection (|θ_max|)", "value": f"{max_deflection:.2f}°"},
            {"label": "Initial Mechanical Energy", "value": f"{e_initial:.4f} J"},
            {"label": "Final Mechanical Energy", "value": f"{e_final:.4f} J"},
            {"label": "Net Energy Dissipated", "value": f"{max(0.0, e_initial - e_final):.4f} J"},
        ]

        log_lines = [
            "=== PENDULUM SIMULATION REPORT ===",
            f"Suspension Length: {l:.2f} m | Bob Mass: {m:.3f} kg",
            f"Initial Angle: {theta0_deg:.1f}° ({theta0:.4f} rad) | Initial Velocity: {omega0:.3f} rad/s",
            f"Viscous Damping Coefficient: {b:.4f} N·m·s/rad",
            f"Driving Torque: {a_drive:.2f} N·m @ {f_drive:.2f} Hz",
            "---------------------------------------",
            f"Harmonic Linear Period (T0): {t0:.3f} s",
            f"Simulated Non-linear Period: {sim_period:.3f} s",
            f"Max Deflection Amplitude: {max_deflection:.2f}°",
            f"Energy Retention: {(e_final/e_initial*100.0 if e_initial > 0 else 100.0):.1f}%",
            "Status: Integration finished with strict error tolerances."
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
                "theta_deg": theta_deg.tolist(),
                "omega": omega.tolist(),
                "energy": e_total.tolist(),
                "bob_x": bob_x.tolist(),
                "bob_y": bob_y.tolist(),
            },
        )
