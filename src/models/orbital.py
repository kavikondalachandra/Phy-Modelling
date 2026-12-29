"""
orbital.py - 3D Two-Body Keplerian orbital mechanics
Concept & Design by K.S.Chandra 2026
"""

import math
from typing import Any, Dict, List
import numpy as np
from scipy.integrate import solve_ivp

from .base import BasePhysicsModel, Parameter, SimulationResult


class OrbitalMechanicsModel(BasePhysicsModel):
    name = "Orbital Mechanics"
    category = "Astrophysics"
    icon = "public"
    description = "Simulates 3D Newtonian two-body celestial orbital motion, Kepler's laws, energy conservation, and orbital elements."

    plot_types = [
        "3D Orbit Trajectory",
        "Orbital Energy vs Time",
        "Angular Momentum vs Time",
        "Radial Distance vs Time",
        "Orbital Speed vs Time",
    ]

    presets = {
        "ISS (Low Earth Orbit, 400km)": {
            "central_mass": 5.972e24,
            "orbiting_mass": 450000.0,
            "semi_major_axis": 6.771e6,
            "eccentricity": 0.001,
            "inclination": 51.6,
            "initial_true_anomaly": 0.0,
            "G": 6.67430e-11,
            "t_max": 5550.0,
        },
        "Geostationary Orbit (GEO)": {
            "central_mass": 5.972e24,
            "orbiting_mass": 3000.0,
            "semi_major_axis": 4.2164e7,
            "eccentricity": 0.0,
            "inclination": 0.0,
            "initial_true_anomaly": 0.0,
            "G": 6.67430e-11,
            "t_max": 86164.0,
        },
        "Molniya Orbit (High Eccentricity)": {
            "central_mass": 5.972e24,
            "orbiting_mass": 1500.0,
            "semi_major_axis": 2.66e7,
            "eccentricity": 0.72,
            "inclination": 63.4,
            "initial_true_anomaly": 0.0,
            "G": 6.67430e-11,
            "t_max": 43200.0,
        },
        "Moon Around Earth": {
            "central_mass": 5.972e24,
            "orbiting_mass": 7.342e22,
            "semi_major_axis": 3.844e8,
            "eccentricity": 0.0549,
            "inclination": 5.14,
            "initial_true_anomaly": 0.0,
            "G": 6.67430e-11,
            "t_max": 2360591.0,  # ~27.3 days
        },
    }

    theory = {
        "title": "Keplerian Two-Body Celestial Dynamics",
        "equation": r"""
\begin{aligned}
\ddot{\mathbf{r}} &= -\frac{\mu}{r^3} \mathbf{r}, \quad \mu = G(M + m) \\
\mathcal{E} &= \frac{v^2}{2} - \frac{\mu}{r} = -\frac{\mu}{2a} \quad \text{(Conserved Specific Energy)} \\
\mathbf{h} &= \mathbf{r} \times \mathbf{v} = \text{const} \quad \text{(Kepler's Second Law)} \\
T &= 2\pi \sqrt{\frac{a^3}{\mu}} \quad \text{(Kepler's Third Law)} \\
r_p &= a(1 - e), \quad r_a = a(1 + e)
\end{aligned}
""",
        "description": "Gravitational attraction creates conic section trajectories (circle, ellipse, parabola, hyperbola). Angular momentum and orbital energy remain conserved invariants throughout the motion.",
    }

    def get_parameters(self) -> List[Parameter]:
        return [
            Parameter(
                name="central_mass",
                label="Central Primary Mass (M)",
                description="Mass of primary celestial body (e.g., Earth = 5.972e24 kg)",
                unit="kg",
                default=5.972e24,
                min_val=1e20,
                max_val=2e30,
                step=1e22,
            ),
            Parameter(
                name="orbiting_mass",
                label="Satellite Mass (m)",
                description="Mass of secondary body",
                unit="kg",
                default=1000.0,
                min_val=1.0,
                max_val=1e25,
                step=100.0,
            ),
            Parameter(
                name="semi_major_axis",
                label="Semi-Major Axis (a)",
                description="Mean orbital radius",
                unit="m",
                default=6.771e6,
                min_val=6.371e6,
                max_val=1e12,
                step=1e5,
            ),
            Parameter(
                name="eccentricity",
                label="Orbit Eccentricity (e)",
                description="Orbital eccentricity (0 = circle, <1 = ellipse)",
                unit="-",
                default=0.01,
                min_val=0.0,
                max_val=0.95,
                step=0.01,
            ),
            Parameter(
                name="inclination",
                label="Orbit Inclination (i)",
                description="Tilt angle with respect to reference equator",
                unit="°",
                default=28.5,
                min_val=0.0,
                max_val=180.0,
                step=1.0,
            ),
            Parameter(
                name="initial_true_anomaly",
                label="Initial True Anomaly (ν₀)",
                description="Starting angular position on orbital ellipse",
                unit="°",
                default=0.0,
                min_val=0.0,
                max_val=360.0,
                step=5.0,
            ),
            Parameter(
                name="G",
                label="Gravitational Constant (G)",
                description="Newtonian gravitational constant",
                unit="m³/(kg·s²)",
                default=6.67430e-11,
                min_val=6.0e-11,
                max_val=7.0e-11,
                step=1e-13,
            ),
            Parameter(
                name="t_max",
                label="Simulation Time (t_max)",
                description="Propagation span in seconds",
                unit="s",
                default=5550.0,
                min_val=100.0,
                max_val=1e8,
                step=500.0,
            ),
        ]

    def simulate(self, params: Dict[str, Any]) -> SimulationResult:
        m_central = float(params.get("central_mass", 5.972e24))
        m_orbiting = float(params.get("orbiting_mass", 1000.0))
        a = float(params.get("semi_major_axis", 6.771e6))
        e = float(params.get("eccentricity", 0.01))
        inc_deg = float(params.get("inclination", 28.5))
        inc = math.radians(inc_deg)
        nu0_deg = float(params.get("initial_true_anomaly", 0.0))
        nu0 = math.radians(nu0_deg)
        g_const = float(params.get("G", 6.67430e-11))
        t_max = float(params.get("t_max", 5550.0))

        mu = g_const * (m_central + m_orbiting)

        # Keplerian theoretical parameters
        t_period = 2.0 * math.pi * math.sqrt((a**3) / mu) if mu > 0 else 5500.0
        r_periapsis = a * (1.0 - e)
        r_apoapsis = a * (1.0 + e)
        v_periapsis = math.sqrt(mu * (2.0 / r_periapsis - 1.0 / a))
        v_apoapsis = math.sqrt(mu * (2.0 / r_apoapsis - 1.0 / a))
        specific_energy_theoretical = -mu / (2.0 * a)

        # Perifocal coordinates setup
        r_mag0 = a * (1.0 - e * e) / (1.0 + e * math.cos(nu0))
        h_mag = math.sqrt(mu * a * (1.0 - e * e))

        # Position in perifocal plane
        r_peri = np.array([r_mag0 * math.cos(nu0), r_mag0 * math.sin(nu0), 0.0])
        # Velocity in perifocal plane
        v_peri = np.array([-(mu / h_mag) * math.sin(nu0), (mu / h_mag) * (e + math.cos(nu0)), 0.0])

        # Inclination rotation matrix around X axis: R_x(inc)
        rot_inc = np.array([
            [1.0, 0.0, 0.0],
            [0.0, math.cos(inc), -math.sin(inc)],
            [0.0, math.sin(inc), math.cos(inc)],
        ])

        r0 = rot_inc @ r_peri
        v0 = rot_inc @ v_peri

        # ODE system: u = [x, y, z, vx, vy, vz]
        def ode(t, u):
            rx, ry, rz, vx, vy, vz = u
            r2 = rx * rx + ry * ry + rz * rz
            r = math.sqrt(r2)
            r3 = r * r2
            ax = -mu * rx / r3
            ay = -mu * ry / r3
            az = -mu * rz / r3
            return [vx, vy, vz, ax, ay, az]

        nt_eval = 500
        t_eval = np.linspace(0.0, t_max, nt_eval)
        u_init = np.concatenate([r0, v0])

        sol = solve_ivp(
            ode,
            [0.0, t_max],
            u_init,
            t_eval=t_eval,
            rtol=1e-8,
            atol=1e-10,
        )

        rx = sol.y[0]
        ry = sol.y[1]
        rz = sol.y[2]
        vx = sol.y[3]
        vy = sol.y[4]
        vz = sol.y[5]

        # Conserved quantities computation
        r_mags = np.sqrt(rx**2 + ry**2 + rz**2)
        v_mags = np.sqrt(vx**2 + vy**2 + vz**2)

        # Specific mechanical energy: v^2 / 2 - mu / r
        ke_spec = 0.5 * (v_mags**2)
        pe_spec = -mu / r_mags
        energy_spec = ke_spec + pe_spec

        # Angular momentum vector: h = r x v
        hx = ry * vz - rz * vy
        hy = rz * vx - rx * vz
        hz = rx * vy - ry * vx
        h_mags = np.sqrt(hx**2 + hy**2 + hz**2)

        # Relative energy conservation error
        energy_drift = float(np.max(np.abs(energy_spec - energy_spec[0])) / abs(energy_spec[0])) if energy_spec[0] != 0 else 0.0

        # Scale coordinates to kilometers for friendly display
        scale_km = 1e-3
        rx_km = (rx * scale_km).tolist()
        ry_km = (ry * scale_km).tolist()
        rz_km = (rz * scale_km).tolist()

        # 3D Orbit Traces
        traces_3d = [
            {
                "x": rx_km,
                "y": ry_km,
                "z": rz_km,
                "type": "scatter3d",
                "mode": "lines",
                "name": "Keplerian Orbit Trajectory",
                "line": {"color": "#38bdf8", "width": 5},
            },
            {
                "x": [0.0],
                "y": [0.0],
                "z": [0.0],
                "type": "scatter3d",
                "mode": "markers",
                "name": "Central Body (M)",
                "marker": {"size": 12, "color": "#facc15", "symbol": "circle"},
            },
            {
                "x": [float(rx_km[0])],
                "y": [float(ry_km[0])],
                "z": [float(rz_km[0])],
                "type": "scatter3d",
                "mode": "markers",
                "name": "Orbit Start Position",
                "marker": {"size": 8, "color": "#10b981"},
            },
            {
                "x": [float(rx_km[np.argmin(r_mags)])],
                "y": [float(ry_km[np.argmin(r_mags)])],
                "z": [float(rz_km[np.argmin(r_mags)])],
                "type": "scatter3d",
                "mode": "markers",
                "name": "Periapsis (r_p)",
                "marker": {"size": 8, "color": "#06b6d4", "symbol": "diamond"},
            },
            {
                "x": [float(rx_km[np.argmax(r_mags)])],
                "y": [float(ry_km[np.argmax(r_mags)])],
                "z": [float(rz_km[np.argmax(r_mags)])],
                "type": "scatter3d",
                "mode": "markers",
                "name": "Apoapsis (r_a)",
                "marker": {"size": 8, "color": "#f43f5e", "symbol": "diamond"},
            },
        ]

        # 2D Traces
        traces_2d = {
            "3D Orbit Trajectory": [
                {
                    "x": (rx * scale_km).tolist(),
                    "y": (ry * scale_km).tolist(),
                    "type": "scatter",
                    "mode": "lines",
                    "name": "Orbital Plane Projection (X vs Y km)",
                    "line": {"color": "#38bdf8", "width": 3},
                },
                {
                    "x": [0.0],
                    "y": [0.0],
                    "type": "scatter",
                    "mode": "markers",
                    "name": "Primary Body",
                    "marker": {"size": 14, "color": "#facc15"},
                },
            ],
            "Orbital Energy vs Time": [
                {
                    "x": t_eval.tolist(),
                    "y": (energy_spec * 1e-6).tolist(),
                    "type": "scatter",
                    "mode": "lines",
                    "name": "Total Specific Energy E (MJ/kg)",
                    "line": {"color": "#eab308", "width": 3},
                },
                {
                    "x": t_eval.tolist(),
                    "y": (ke_spec * 1e-6).tolist(),
                    "type": "scatter",
                    "mode": "lines",
                    "name": "Specific Kinetic Energy (MJ/kg)",
                    "line": {"color": "#f43f5e", "width": 2},
                },
                {
                    "x": t_eval.tolist(),
                    "y": (pe_spec * 1e-6).tolist(),
                    "type": "scatter",
                    "mode": "lines",
                    "name": "Specific Potential Energy (MJ/kg)",
                    "line": {"color": "#06b6d4", "width": 2},
                },
            ],
            "Angular Momentum vs Time": [
                {
                    "x": t_eval.tolist(),
                    "y": (h_mags * 1e-6).tolist(),
                    "type": "scatter",
                    "mode": "lines",
                    "name": "Specific Angular Momentum |h| (10⁶ m²/s)",
                    "line": {"color": "#10b981", "width": 3},
                },
            ],
            "Radial Distance vs Time": [
                {
                    "x": t_eval.tolist(),
                    "y": (r_mags * scale_km).tolist(),
                    "type": "scatter",
                    "mode": "lines",
                    "name": "Radial Distance r(t) (km)",
                    "line": {"color": "#a855f7", "width": 2.5},
                },
            ],
            "Orbital Speed vs Time": [
                {
                    "x": t_eval.tolist(),
                    "y": (v_mags * scale_km).tolist(),
                    "type": "scatter",
                    "mode": "lines",
                    "name": "Orbital Speed v(t) (km/s)",
                    "line": {"color": "#ec4899", "width": 2.5},
                },
            ],
        }

        # Animation frames
        frame_indices = np.linspace(0, nt_eval - 1, 40, dtype=int)
        animation_frames = []
        for idx in frame_indices:
            cur_t = float(t_eval[idx])
            cur_x = float(rx_km[idx])
            cur_y = float(ry_km[idx])
            cur_z = float(rz_km[idx])
            cur_v = float(v_mags[idx])
            cur_r = float(r_mags[idx])

            animation_frames.append({
                "frame": int(idx),
                "time": round(cur_t, 1),
                "traces": [
                    {
                        "x": rx_km[: idx + 1],
                        "y": ry_km[: idx + 1],
                        "z": rz_km[: idx + 1],
                        "type": "scatter3d",
                        "mode": "lines",
                        "name": "Orbit Trail",
                        "line": {"color": "#38bdf8", "width": 4},
                    },
                    {
                        "x": [cur_x],
                        "y": [cur_y],
                        "z": [cur_z],
                        "type": "scatter3d",
                        "mode": "markers",
                        "name": "Satellite",
                        "marker": {"size": 7, "color": "#f43f5e"},
                    },
                    {
                        "x": [0.0],
                        "y": [0.0],
                        "z": [0.0],
                        "type": "scatter3d",
                        "mode": "markers",
                        "name": "Primary",
                        "marker": {"size": 12, "color": "#facc15"},
                    },
                ],
                "metrics": {
                    "Time": f"{cur_t:.1f} s ({(cur_t/3600.0):.2f} h)",
                    "Altitude / r": f"{(cur_r*1e-3):.1f} km",
                    "Speed": f"{(cur_v*1e-3):.3f} km/s",
                    "Specific Energy": f"{(float(energy_spec[idx])*1e-6):.3f} MJ/kg",
                },
            })

        metadata = [
            {"label": "Orbital Period (T)", "value": f"{t_period:.1f} s ({t_period/3600.0:.2f} h)"},
            {"label": "Semi-Major Axis (a)", "value": f"{a*1e-3:.1f} km"},
            {"label": "Eccentricity (e)", "value": f"{e:.4f}"},
            {"label": "Inclination (i)", "value": f"{inc_deg:.1f}°"},
            {"label": "Periapsis Radius (r_p)", "value": f"{r_periapsis*1e-3:.1f} km"},
            {"label": "Apoapsis Radius (r_a)", "value": f"{r_apoapsis*1e-3:.1f} km"},
            {"label": "Periapsis Speed (v_p)", "value": f"{v_periapsis*1e-3:.3f} km/s"},
            {"label": "Apoapsis Speed (v_a)", "value": f"{v_apoapsis*1e-3:.3f} km/s"},
            {"label": "Specific Energy Drift", "value": f"{energy_drift:.2e} (Strict Conservation)"},
            {"label": "Specific Angular Momentum", "value": f"{h_mag*1e-6:.3f} × 10⁶ m²/s"},
        ]

        log_lines = [
            "=== TWO-BODY ORBITAL REPORT ===",
            f"Primary Mass: {m_central:.3e} kg | Satellite Mass: {m_orbiting:.1f} kg",
            f"Standard Gravitational Parameter: mu = {mu:.5e} m³/s²",
            f"Semi-Major Axis: {a*1e-3:.2f} km | Eccentricity: {e:.4f}",
            f"Inclination: {inc_deg:.1f}°",
            "---------------------------------------",
            f"Orbital Period: {t_period:.1f} s ({(t_period/3600.0):.2f} hours)",
            f"Periapsis: {r_periapsis*1e-3:.2f} km @ {v_periapsis*1e-3:.3f} km/s",
            f"Apoapsis: {r_apoapsis*1e-3:.2f} km @ {v_apoapsis*1e-3:.3f} km/s",
            f"Energy Conservation Invariant: E = {specific_energy_theoretical*1e-6:.4f} MJ/kg",
            f"Integration Relative Error: {energy_drift:.2e}",
            "Status: 3D Keplerian equations integrated with high-order Runge-Kutta."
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
                "x_km": rx_km,
                "y_km": ry_km,
                "z_km": rz_km,
                "v_kms": (v_mags * scale_km).tolist(),
            },
        )
