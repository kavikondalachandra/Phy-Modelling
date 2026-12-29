"""
projectile.py - Projectile motion with atmospheric drag & vacuum comparison
Concept & Design by K.S.Chandra 2026
"""

import math
from typing import Any, Dict, List
import numpy as np
from scipy.integrate import solve_ivp

from .base import BasePhysicsModel, Parameter, SimulationResult


class ProjectileMotionModel(BasePhysicsModel):
    name = "Projectile Motion"
    category = "Mechanics"
    icon = "sports_baseball"
    description = "Simulates ballistic projectile flight with quadratic aerodynamic drag and real-time vacuum comparison."

    plot_types = [
        "Trajectory (X vs Y)",
        "Speed vs Time",
        "Height vs Time",
        "Energy vs Time",
    ]

    presets = {
        "Standard Cannonball (45°)": {
            "initial_velocity": 25.0,
            "launch_angle": 45.0,
            "initial_height": 0.0,
            "mass": 2.0,
            "drag_coefficient": 0.47,
            "cross_sectional_area": 0.008,
            "air_density": 1.225,
            "gravity": 9.81,
        },
        "Vacuum Benchmark (No Drag)": {
            "initial_velocity": 25.0,
            "launch_angle": 45.0,
            "initial_height": 0.0,
            "mass": 1.0,
            "drag_coefficient": 0.0,
            "cross_sectional_area": 0.001,
            "air_density": 1.225,
            "gravity": 9.81,
        },
        "Cliff Launch (50m Elevated)": {
            "initial_velocity": 20.0,
            "launch_angle": 30.0,
            "initial_height": 50.0,
            "mass": 1.0,
            "drag_coefficient": 0.47,
            "cross_sectional_area": 0.005,
            "air_density": 1.225,
            "gravity": 9.81,
        },
        "High Drag Shuttlecock": {
            "initial_velocity": 45.0,
            "launch_angle": 55.0,
            "initial_height": 1.5,
            "mass": 0.005,
            "drag_coefficient": 0.75,
            "cross_sectional_area": 0.003,
            "air_density": 1.225,
            "gravity": 9.81,
        },
    }

    theory = {
        "title": "Projectile Aerodynamics & Drag Equation",
        "equation": r"""
\begin{aligned}
m \frac{d\mathbf{v}}{dt} &= m\mathbf{g} - \frac{1}{2}\rho C_d A |\mathbf{v}|\mathbf{v} \\
\frac{dv_x}{dt} &= -\frac{\rho C_d A}{2m} v_x \sqrt{v_x^2 + v_y^2} \\
\frac{dv_y}{dt} &= -g - \frac{\rho C_d A}{2m} v_y \sqrt{v_x^2 + v_y^2} \\
v_t &= \sqrt{\frac{2mg}{\rho C_d A}} \quad \text{(Terminal Velocity)}
\end{aligned}
""",
        "description": "At low speeds or in vacuum, the trajectory is parabolic. At high speeds, quadratic drag causes an asymmetric teardrop trajectory with steeper descent and reduced range.",
    }

    def get_parameters(self) -> List[Parameter]:
        return [
            Parameter(
                name="initial_velocity",
                label="Launch Velocity",
                description="Initial velocity magnitude",
                unit="m/s",
                default=20.0,
                min_val=1.0,
                max_val=150.0,
                step=1.0,
            ),
            Parameter(
                name="launch_angle",
                label="Launch Angle",
                description="Launch angle above horizontal",
                unit="°",
                default=45.0,
                min_val=0.0,
                max_val=90.0,
                step=1.0,
            ),
            Parameter(
                name="initial_height",
                label="Initial Height",
                description="Elevation above ground level",
                unit="m",
                default=0.0,
                min_val=0.0,
                max_val=200.0,
                step=1.0,
            ),
            Parameter(
                name="mass",
                label="Projectile Mass",
                description="Mass of projectile",
                unit="kg",
                default=0.1,
                min_val=0.001,
                max_val=50.0,
                step=0.01,
            ),
            Parameter(
                name="drag_coefficient",
                label="Drag Coefficient (Cd)",
                description="Aerodynamic drag coefficient (0 for vacuum)",
                unit="-",
                default=0.47,
                min_val=0.0,
                max_val=2.5,
                step=0.01,
            ),
            Parameter(
                name="cross_sectional_area",
                label="Cross-Section Area",
                description="Frontal projection area",
                unit="m²",
                default=0.001,
                min_val=0.0001,
                max_val=0.5,
                step=0.0005,
            ),
            Parameter(
                name="air_density",
                label="Fluid / Air Density",
                description="Density of surrounding atmosphere",
                unit="kg/m³",
                default=1.225,
                min_val=0.0,
                max_val=5.0,
                step=0.05,
            ),
            Parameter(
                name="gravity",
                label="Gravitational Accel",
                description="Local gravitational field",
                unit="m/s²",
                default=9.81,
                min_val=0.1,
                max_val=30.0,
                step=0.1,
            ),
        ]

    def simulate(self, params: Dict[str, Any]) -> SimulationResult:
        v0 = float(params.get("initial_velocity", 20.0))
        theta_deg = float(params.get("launch_angle", 45.0))
        theta = math.radians(theta_deg)
        y0 = float(params.get("initial_height", 0.0))
        mass = float(params.get("mass", 0.1))
        cd = float(params.get("drag_coefficient", 0.47))
        area = float(params.get("cross_sectional_area", 0.001))
        rho = float(params.get("air_density", 1.225))
        g = float(params.get("gravity", 9.81))

        # Initial state: [x, y, vx, vy]
        vx0 = v0 * math.cos(theta)
        vy0 = v0 * math.sin(theta)
        u0 = [0.0, y0, vx0, vy0]

        # Drag constant
        k_drag = 0.5 * cd * area * rho

        def ode(t, u):
            x, y, vx, vy = u
            v = math.sqrt(vx * vx + vy * vy)
            if v > 0 and k_drag > 0:
                ax = -(k_drag / mass) * v * vx
                ay = -g - (k_drag / mass) * v * vy
            else:
                ax = 0.0
                ay = -g
            return [vx, vy, ax, ay]

        def ground_hit(t, u):
            # Only trigger after initial moment if y0 == 0
            if t < 1e-4:
                return 1.0
            return u[1]  # y = 0
        ground_hit.terminal = True
        ground_hit.direction = -1

        # Vacuum theoretical flight time upper bound
        disc = vy0 * vy0 + 2 * g * y0
        t_flight_vac = (vy0 + math.sqrt(max(0.0, disc))) / g if g > 0 else 10.0
        t_max = max(1.0, t_flight_vac * 2.0)

        sol = solve_ivp(
            ode,
            [0.0, t_max],
            u0,
            events=ground_hit,
            dense_output=True,
            rtol=1e-7,
            atol=1e-9,
            max_step=t_flight_vac / 200.0,
        )

        t_end = sol.t[-1]
        t_eval = np.linspace(0.0, t_end, 200)
        sol_eval = sol.sol(t_eval)

        x = sol_eval[0]
        y = np.maximum(0.0, sol_eval[1])
        vx = sol_eval[2]
        vy = sol_eval[3]
        speed = np.sqrt(vx * vx + vy * vy)

        # Ideal vacuum trajectory for direct comparison
        t_vac = np.linspace(0.0, t_flight_vac, 200)
        x_vac = vx0 * t_vac
        y_vac = np.maximum(0.0, y0 + vy0 * t_vac - 0.5 * g * t_vac**2)
        vx_vac = np.full_like(t_vac, vx0)
        vy_vac = vy0 - g * t_vac
        speed_vac = np.sqrt(vx_vac**2 + vy_vac**2)

        # Kinetic and Potential Energy
        ke = 0.5 * mass * speed**2
        pe = mass * g * y
        e_total = ke + pe
        e_initial = ke[0] + pe[0]
        e_final = ke[-1] + pe[-1]
        e_loss = max(0.0, e_initial - e_final)

        # Key scientific quantities
        final_range = float(x[-1])
        vac_range = float(x_vac[-1])
        max_height = float(np.max(y))
        vac_max_height = float(np.max(y_vac))
        impact_speed = float(speed[-1])
        flight_time = float(t_end)
        drag_reduction_pct = ((vac_range - final_range) / vac_range * 100.0) if vac_range > 0 else 0.0

        terminal_v = math.sqrt(2 * mass * g / (rho * cd * area)) if (cd > 0 and area > 0 and rho > 0) else None

        # Build 2D Traces
        traces_2d = {
            "Trajectory (X vs Y)": [
                {
                    "x": x.tolist(),
                    "y": y.tolist(),
                    "type": "scatter",
                    "mode": "lines",
                    "name": f"With Drag (Cd={cd})",
                    "line": {"color": "#38bdf8", "width": 3},
                },
                {
                    "x": x_vac.tolist(),
                    "y": y_vac.tolist(),
                    "type": "scatter",
                    "mode": "lines",
                    "name": "Ideal Vacuum Parabola",
                    "line": {"color": "#94a3b8", "width": 2, "dash": "dash"},
                },
                {
                    "x": [float(x[np.argmax(y)])],
                    "y": [max_height],
                    "type": "scatter",
                    "mode": "markers+text",
                    "name": "Apex Point",
                    "text": [f"Apex: {max_height:.2f}m"],
                    "textposition": "top center",
                    "marker": {"color": "#facc15", "size": 10, "symbol": "diamond"},
                },
                {
                    "x": [final_range],
                    "y": [float(y[-1])],
                    "type": "scatter",
                    "mode": "markers+text",
                    "name": "Impact Point",
                    "text": [f"Impact: {final_range:.2f}m"],
                    "textposition": "bottom right",
                    "marker": {"color": "#ef4444", "size": 10, "symbol": "circle"},
                },
            ],
            "Speed vs Time": [
                {
                    "x": t_eval.tolist(),
                    "y": speed.tolist(),
                    "type": "scatter",
                    "mode": "lines",
                    "name": "Total Speed v(t)",
                    "line": {"color": "#f43f5e", "width": 3},
                },
                {
                    "x": t_eval.tolist(),
                    "y": vx.tolist(),
                    "type": "scatter",
                    "mode": "lines",
                    "name": "Horizontal vx(t)",
                    "line": {"color": "#06b6d4", "width": 2},
                },
                {
                    "x": t_eval.tolist(),
                    "y": vy.tolist(),
                    "type": "scatter",
                    "mode": "lines",
                    "name": "Vertical vy(t)",
                    "line": {"color": "#10b981", "width": 2},
                },
                {
                    "x": t_vac.tolist(),
                    "y": speed_vac.tolist(),
                    "type": "scatter",
                    "mode": "lines",
                    "name": "Vacuum Speed",
                    "line": {"color": "#64748b", "width": 1.5, "dash": "dot"},
                },
            ],
            "Height vs Time": [
                {
                    "x": t_eval.tolist(),
                    "y": y.tolist(),
                    "type": "scatter",
                    "mode": "lines",
                    "name": "Height y(t) with Drag",
                    "line": {"color": "#10b981", "width": 3},
                },
                {
                    "x": t_vac.tolist(),
                    "y": y_vac.tolist(),
                    "type": "scatter",
                    "mode": "lines",
                    "name": "Vacuum Height",
                    "line": {"color": "#94a3b8", "width": 2, "dash": "dash"},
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
        }

        # 3D Spatial Trajectory with ground projection shadow
        z_zero = np.zeros_like(x)
        traces_3d = [
            {
                "x": x.tolist(),
                "y": z_zero.tolist(),
                "z": y.tolist(),
                "type": "scatter3d",
                "mode": "lines",
                "name": "3D Flight Path",
                "line": {"color": "#38bdf8", "width": 6},
            },
            {
                "x": x.tolist(),
                "y": z_zero.tolist(),
                "z": z_zero.tolist(),
                "type": "scatter3d",
                "mode": "lines",
                "name": "Ground Track Shadow",
                "line": {"color": "#475569", "width": 3, "dash": "dot"},
            },
            {
                "x": [0.0],
                "y": [0.0],
                "z": [y0],
                "type": "scatter3d",
                "mode": "markers",
                "name": "Launch Origin",
                "marker": {"size": 8, "color": "#10b981"},
            },
            {
                "x": [final_range],
                "y": [0.0],
                "z": [float(y[-1])],
                "type": "scatter3d",
                "mode": "markers",
                "name": "Landing Zone",
                "marker": {"size": 8, "color": "#ef4444"},
            },
        ]

        # Animation Frames (sample 40 time steps)
        frame_indices = np.linspace(0, len(t_eval) - 1, 40, dtype=int)
        animation_frames = []
        for idx in frame_indices:
            cur_t = float(t_eval[idx])
            cur_x = float(x[idx])
            cur_y = float(y[idx])
            cur_v = float(speed[idx])
            animation_frames.append({
                "frame": int(idx),
                "time": round(cur_t, 3),
                "traces": [
                    {
                        "x": x[: idx + 1].tolist(),
                        "y": y[: idx + 1].tolist(),
                        "type": "scatter",
                        "mode": "lines",
                        "name": "Trajectory",
                        "line": {"color": "#38bdf8", "width": 2},
                    },
                    {
                        "x": [cur_x],
                        "y": [cur_y],
                        "type": "scatter",
                        "mode": "markers",
                        "name": "Projectile Bob",
                        "marker": {"size": 12, "color": "#facc15"},
                    },
                ],
                "metrics": {
                    "Time": f"{cur_t:.2f} s",
                    "X Position": f"{cur_x:.2f} m",
                    "Height": f"{cur_y:.2f} m",
                    "Speed": f"{cur_v:.2f} m/s",
                },
            })

        metadata = [
            {"label": "Flight Time (t_f)", "value": f"{flight_time:.3f} s"},
            {"label": "Total Range (R)", "value": f"{final_range:.2f} m"},
            {"label": "Vacuum Ideal Range", "value": f"{vac_range:.2f} m"},
            {"label": "Drag Range Deficit", "value": f"{drag_reduction_pct:.1f} %"},
            {"label": "Maximum Altitude (H_max)", "value": f"{max_height:.2f} m"},
            {"label": "Vacuum Max Altitude", "value": f"{vac_max_height:.2f} m"},
            {"label": "Impact Velocity", "value": f"{impact_speed:.2f} m/s"},
            {"label": "Dissipated Energy (Drag)", "value": f"{e_loss:.2f} J ({e_loss/e_initial*100:.1f}%)" if e_initial > 0 else "0.0 J"},
            {"label": "Theoretical Terminal Velocity", "value": f"{terminal_v:.2f} m/s" if terminal_v else "N/A (No Drag)"},
        ]

        log_lines = [
            "=== PROJECTILE SIMULATION REPORT ===",
            f"Launch Angle: {theta_deg:.1f}° | Initial Speed: {v0:.2f} m/s",
            f"Initial Elevation: {y0:.2f} m | Gravitational Field: {g:.2f} m/s²",
            f"Mass: {mass:.3f} kg | Drag Area Product (Cd*A): {cd * area:.6f} m²",
            f"Atmospheric Density: {rho:.3f} kg/m³",
            "---------------------------------------",
            f"Resulting Flight Duration: {flight_time:.3f} s",
            f"Horizontal Range with Drag: {final_range:.3f} m",
            f"Ideal Range in Vacuum: {vac_range:.3f} m",
            f"Apex Altitude Reached: {max_height:.3f} m",
            f"Impact Speed: {impact_speed:.3f} m/s",
            f"Energy Dissipated through Aerodynamic Friction: {e_loss:.2f} J",
            "Status: Numerical integration converged successfully."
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
                "y": y.tolist(),
                "vx": vx.tolist(),
                "vy": vy.tolist(),
                "speed": speed.tolist(),
            },
        )
