"""
electric_field.py - 3D Electrostatic vector fields, potentials, and particle trajectories
Concept & Design by K.S.Chandra 2026
"""

import math
from typing import Any, Dict, List
import numpy as np
from scipy.integrate import solve_ivp

from .base import BasePhysicsModel, Parameter, SimulationResult


class ElectricFieldModel(BasePhysicsModel):
    name = "Electric Field"
    category = "Electromagnetism"
    icon = "flash_on"
    description = "Simulates 3D electrostatic fields, equipotential manifolds, and charged particle trajectories under Coulomb forces."

    plot_types = [
        "3D Trajectory & Field",
        "2D Equipotentials & Trajectory",
        "Electrostatic Potential vs Time",
        "Kinetic Energy vs Time",
    ]

    presets = {
        "Electric Dipole Orbit": {
            "charge_config": "dipole",
            "particle_charge": -1.602e-19,  # electron
            "particle_mass": 9.109e-31,
            "initial_position_x": 0.08,
            "initial_position_y": 0.0,
            "initial_position_z": 0.0,
            "initial_velocity_x": 0.0,
            "initial_velocity_y": 1.5e6,
            "initial_velocity_z": 0.0,
            "t_max": 1.2e-8,
        },
        "Rutherford Scattering": {
            "charge_config": "single_positive",
            "particle_charge": 1.602e-19,  # proton/alpha
            "particle_mass": 1.673e-27,
            "initial_position_x": -0.15,
            "initial_position_y": 0.02,
            "initial_position_z": 0.0,
            "initial_velocity_x": 1.0e5,
            "initial_velocity_y": 0.0,
            "initial_velocity_z": 0.0,
            "t_max": 3.0e-6,
        },
        "Quadrupole Saddle Trap": {
            "charge_config": "quadrupole",
            "particle_charge": 1.602e-19,
            "particle_mass": 9.109e-31,
            "initial_position_x": 0.02,
            "initial_position_y": 0.02,
            "initial_position_z": 0.0,
            "initial_velocity_x": -2.0e5,
            "initial_velocity_y": 3.0e5,
            "initial_velocity_z": 0.0,
            "t_max": 5.0e-9,
        },
        "Parallel Plate CRT Deflector": {
            "charge_config": "parallel_plates",
            "particle_charge": -1.602e-19,
            "particle_mass": 9.109e-31,
            "initial_position_x": 0.0,
            "initial_position_y": -0.12,
            "initial_position_z": 0.0,
            "initial_velocity_x": 0.0,
            "initial_velocity_y": 3.0e6,
            "initial_velocity_z": 0.0,
            "t_max": 8.0e-8,
        },
    }

    theory = {
        "title": "Coulomb's Law & Lorentz Electrostatic Force",
        "equation": r"""
\begin{aligned}
\mathbf{E}(\mathbf{r}) &= \sum_{i} \frac{k_e q_i (\mathbf{r} - \mathbf{r}_i)}{(|\mathbf{r} - \mathbf{r}_i|^2 + \epsilon^2)^{3/2}} \\
V(\mathbf{r}) &= \sum_{i} \frac{k_e q_i}{\sqrt{|\mathbf{r} - \mathbf{r}_i|^2 + \epsilon^2}} \\
m \frac{d^2\mathbf{r}}{dt^2} &= q \mathbf{E}(\mathbf{r}), \quad k_e = \frac{1}{4\pi\varepsilon_0} \approx 8.988\times 10^9 \text{ N}\cdot\text{m}^2/\text{C}^2 \\
E_{\text{total}} &= \frac{1}{2}m v^2 + q V(\mathbf{r}) = \text{const}
\end{aligned}
""",
        "description": "Coulomb's law dictates inverse-square radial fields with positive charges acting as divergence sources and negative charges as sinks. The test charge conserves total mechanical + electrostatic energy.",
    }

    K_E = 8.9875517923e9  # N*m^2/C^2

    def get_parameters(self) -> List[Parameter]:
        return [
            Parameter(
                name="charge_config",
                label="Charge Configuration",
                description="Spatial geometry of field sources",
                unit="-",
                default="dipole",
                param_type="select",
                options=["dipole", "single_positive", "single_negative", "quadrupole", "parallel_plates"],
            ),
            Parameter(
                name="particle_charge",
                label="Test Charge (q)",
                description="Charge of moving particle",
                unit="C",
                default=-1.602e-19,
                min_val=-1e-18,
                max_val=1e-18,
                step=1e-20,
            ),
            Parameter(
                name="particle_mass",
                label="Test Mass (m)",
                description="Inertial mass of moving particle",
                unit="kg",
                default=9.109e-31,
                min_val=1e-31,
                max_val=1e-25,
                step=1e-31,
            ),
            Parameter(
                name="initial_position_x",
                label="Initial X",
                description="Starting X coordinate",
                unit="m",
                default=0.08,
                min_val=-0.3,
                max_val=0.3,
                step=0.01,
            ),
            Parameter(
                name="initial_position_y",
                label="Initial Y",
                description="Starting Y coordinate",
                unit="m",
                default=0.0,
                min_val=-0.3,
                max_val=0.3,
                step=0.01,
            ),
            Parameter(
                name="initial_position_z",
                label="Initial Z",
                description="Starting Z coordinate",
                unit="m",
                default=0.0,
                min_val=-0.3,
                max_val=0.3,
                step=0.01,
            ),
            Parameter(
                name="initial_velocity_x",
                label="Initial Velocity Vx",
                description="Starting X velocity",
                unit="m/s",
                default=0.0,
                min_val=-1e7,
                max_val=1e7,
                step=1e5,
            ),
            Parameter(
                name="initial_velocity_y",
                label="Initial Velocity Vy",
                description="Starting Y velocity",
                unit="m/s",
                default=1.5e6,
                min_val=-1e7,
                max_val=1e7,
                step=1e5,
            ),
            Parameter(
                name="initial_velocity_z",
                label="Initial Velocity Vz",
                description="Starting Z velocity",
                unit="m/s",
                default=0.0,
                min_val=-1e7,
                max_val=1e7,
                step=1e5,
            ),
            Parameter(
                name="t_max",
                label="Simulation Duration",
                description="Time propagation span",
                unit="s",
                default=1.2e-8,
                min_val=1e-11,
                max_val=1e-5,
                step=1e-10,
            ),
        ]

    def _get_charges(self, config_name: str) -> List[Dict[str, Any]]:
        q_ref = 1.602e-19
        if config_name == "single_positive":
            return [{"q": q_ref, "pos": [0.0, 0.0, 0.0]}]
        elif config_name == "single_negative":
            return [{"q": -q_ref, "pos": [0.0, 0.0, 0.0]}]
        elif config_name == "quadrupole":
            d = 0.05
            return [
                {"q": q_ref, "pos": [d, 0.0, 0.0]},
                {"q": -q_ref, "pos": [-d, 0.0, 0.0]},
                {"q": -q_ref, "pos": [0.0, d, 0.0]},
                {"q": q_ref, "pos": [0.0, -d, 0.0]},
            ]
        elif config_name == "parallel_plates":
            charges = []
            ys = np.linspace(-0.08, 0.08, 9)
            for y_val in ys:
                charges.append({"q": q_ref * 0.3, "pos": [-0.05, float(y_val), 0.0]})
                charges.append({"q": -q_ref * 0.3, "pos": [0.05, float(y_val), 0.0]})
            return charges
        else:
            # Default Dipole (+q, -q)
            return [
                {"q": q_ref, "pos": [0.04, 0.0, 0.0]},
                {"q": -q_ref, "pos": [-0.04, 0.0, 0.0]},
            ]

    def _electric_field_at(self, pos: np.ndarray, charges: List[Dict[str, Any]], eps2: float = 1e-5) -> np.ndarray:
        ef = np.zeros(3)
        for ch in charges:
            r_vec = pos - np.array(ch["pos"])
            dist_sq = np.dot(r_vec, r_vec) + eps2
            dist_cubed = dist_sq * math.sqrt(dist_sq)
            ef += (self.K_E * ch["q"] / dist_cubed) * r_vec
        return ef

    def _potential_at(self, pos: np.ndarray, charges: List[Dict[str, Any]], eps2: float = 1e-5) -> float:
        v = 0.0
        for ch in charges:
            r_vec = pos - np.array(ch["pos"])
            dist = math.sqrt(np.dot(r_vec, r_vec) + eps2)
            v += (self.K_E * ch["q"]) / dist
        return v

    def simulate(self, params: Dict[str, Any]) -> SimulationResult:
        cfg = str(params.get("charge_config", "dipole"))
        q = float(params.get("particle_charge", -1.602e-19))
        m = float(params.get("particle_mass", 9.109e-31))
        r0 = np.array([
            float(params.get("initial_position_x", 0.08)),
            float(params.get("initial_position_y", 0.0)),
            float(params.get("initial_position_z", 0.0)),
        ])
        v0 = np.array([
            float(params.get("initial_velocity_x", 0.0)),
            float(params.get("initial_velocity_y", 1.5e6)),
            float(params.get("initial_velocity_z", 0.0)),
        ])
        t_max = float(params.get("t_max", 1.2e-8))

        charges = self._get_charges(cfg)

        def ode(t, state):
            rx, ry, rz, vx, vy, vz = state
            pos = np.array([rx, ry, rz])
            ef = self._electric_field_at(pos, charges)
            acc = (q / m) * ef
            return [vx, vy, vz, acc[0], acc[1], acc[2]]

        nt_eval = 400
        t_eval = np.linspace(0.0, t_max, nt_eval)
        u_init = np.concatenate([r0, v0])

        sol = solve_ivp(
            ode,
            [0.0, t_max],
            u_init,
            t_eval=t_eval,
            rtol=1e-7,
            atol=1e-9,
        )

        rx = sol.y[0]
        ry = sol.y[1]
        rz = sol.y[2]
        vx = sol.y[3]
        vy = sol.y[4]
        vz = sol.y[5]

        speed = np.sqrt(vx**2 + vy**2 + vz**2)
        ke = 0.5 * m * (speed**2)

        # Potential along trajectory
        potentials = np.array([self._potential_at(np.array([rx[i], ry[i], rz[i]]), charges) for i in range(len(t_eval))])
        pe = q * potentials
        e_total = ke + pe
        e_drift = float(np.max(np.abs(e_total - e_total[0])) / abs(e_total[0])) if abs(e_total[0]) > 1e-35 else 0.0

        # Create 3D Vector Cones grid (sample 9x9 in XY plane)
        xs = np.linspace(-0.15, 0.15, 9)
        ys = np.linspace(-0.15, 0.15, 9)
        cone_x, cone_y, cone_z = [], [], []
        cone_u, cone_v, cone_w = [], [], []

        for xi in xs:
            for yj in ys:
                field_vec = self._electric_field_at(np.array([xi, yj, 0.0]), charges)
                cone_x.append(float(xi))
                cone_y.append(float(yj))
                cone_z.append(0.0)
                cone_u.append(float(field_vec[0]))
                cone_v.append(float(field_vec[1]))
                cone_w.append(float(field_vec[2]))

        # Source charge positions
        src_x = [float(ch["pos"][0]) for ch in charges]
        src_y = [float(ch["pos"][1]) for ch in charges]
        src_z = [float(ch["pos"][2]) for ch in charges]
        src_colors = ["#ef4444" if ch["q"] > 0 else "#06b6d4" for ch in charges]
        src_labels = [f"+Q ({ch['q']:.1e} C)" if ch["q"] > 0 else f"-Q ({ch['q']:.1e} C)" for ch in charges]

        # 3D Traces
        traces_3d = [
            {
                "x": rx.tolist(),
                "y": ry.tolist(),
                "z": rz.tolist(),
                "type": "scatter3d",
                "mode": "lines",
                "name": "Particle Trajectory",
                "line": {"color": "#38bdf8", "width": 6},
            },
            {
                "x": src_x,
                "y": src_y,
                "z": src_z,
                "type": "scatter3d",
                "mode": "markers+text",
                "name": "Source Charges",
                "text": src_labels,
                "textposition": "top center",
                "marker": {"size": 10, "color": src_colors},
            },
            {
                "x": cone_x,
                "y": cone_y,
                "z": cone_z,
                "u": cone_u,
                "v": cone_v,
                "w": cone_w,
                "type": "cone",
                "name": "E-Field Vector Cones",
                "sizemode": "scaled",
                "sizeref": 1.2,
                "colorscale": "Turbo",
                "showscale": False,
            },
        ]

        # 2D Potential Contours in XY Plane
        grid_2d_x = np.linspace(-0.15, 0.15, 40)
        grid_2d_y = np.linspace(-0.15, 0.15, 40)
        pot_2d = np.zeros((40, 40))
        for i, xi in enumerate(grid_2d_x):
            for j, yj in enumerate(grid_2d_y):
                pot_2d[j, i] = self._potential_at(np.array([xi, yj, 0.0]), charges)

        traces_2d = {
            "3D Trajectory & Field": [
                {
                    "x": rx.tolist(),
                    "y": ry.tolist(),
                    "type": "scatter",
                    "mode": "lines",
                    "name": "Trajectory (X vs Y)",
                    "line": {"color": "#38bdf8", "width": 3},
                },
                {
                    "x": src_x,
                    "y": src_y,
                    "type": "scatter",
                    "mode": "markers",
                    "name": "Source Charges",
                    "marker": {"size": 12, "color": src_colors},
                },
            ],
            "2D Equipotentials & Trajectory": [
                {
                    "x": grid_2d_x.tolist(),
                    "y": grid_2d_y.tolist(),
                    "z": pot_2d.tolist(),
                    "type": "contour",
                    "colorscale": "Plasma",
                    "contours": {"coloring": "heatmap", "showlabels": True},
                    "colorbar": {"title": "Potential (V)"},
                },
                {
                    "x": rx.tolist(),
                    "y": ry.tolist(),
                    "type": "scatter",
                    "mode": "lines",
                    "name": "Particle Path",
                    "line": {"color": "#38bdf8", "width": 3},
                },
            ],
            "Electrostatic Potential vs Time": [
                {
                    "x": (t_eval * 1e9).tolist(),
                    "y": potentials.tolist(),
                    "type": "scatter",
                    "mode": "lines",
                    "name": "Electrostatic Potential V(t)",
                    "line": {"color": "#10b981", "width": 3},
                },
            ],
            "Kinetic Energy vs Time": [
                {
                    "x": (t_eval * 1e9).tolist(),
                    "y": (ke * 1e19).tolist(),
                    "type": "scatter",
                    "mode": "lines",
                    "name": "Kinetic Energy (10⁻¹⁹ J)",
                    "line": {"color": "#f43f5e", "width": 2.5},
                },
                {
                    "x": (t_eval * 1e9).tolist(),
                    "y": (e_total * 1e19).tolist(),
                    "type": "scatter",
                    "mode": "lines",
                    "name": "Total Energy (10⁻¹⁹ J)",
                    "line": {"color": "#eab308", "width": 2, "dash": "dash"},
                },
            ],
        }

        # Animation frames
        frame_indices = np.linspace(0, nt_eval - 1, 40, dtype=int)
        animation_frames = []
        for idx in frame_indices:
            cur_t = float(t_eval[idx])
            cur_x = float(rx[idx])
            cur_y = float(ry[idx])
            cur_z = float(rz[idx])
            cur_v = float(speed[idx])

            animation_frames.append({
                "frame": int(idx),
                "time": round(cur_t * 1e9, 3),
                "traces": [
                    {
                        "x": rx[: idx + 1].tolist(),
                        "y": ry[: idx + 1].tolist(),
                        "z": rz[: idx + 1].tolist(),
                        "type": "scatter3d",
                        "mode": "lines",
                        "name": "Trajectory",
                        "line": {"color": "#38bdf8", "width": 5},
                    },
                    {
                        "x": [cur_x],
                        "y": [cur_y],
                        "z": [cur_z],
                        "type": "scatter3d",
                        "mode": "markers",
                        "name": "Test Charge",
                        "marker": {"size": 8, "color": "#facc15"},
                    },
                    {
                        "x": src_x,
                        "y": src_y,
                        "z": src_z,
                        "type": "scatter3d",
                        "mode": "markers",
                        "name": "Sources",
                        "marker": {"size": 10, "color": src_colors},
                    },
                ],
                "metrics": {
                    "Time": f"{cur_t*1e9:.2f} ns",
                    "Speed": f"{cur_v*1e-3:.2f} km/s",
                    "Local Potential": f"{float(potentials[idx]):.2f} V",
                },
            })

        metadata = [
            {"label": "Charge Configuration", "value": cfg.replace("_", " ").title()},
            {"label": "Particle Charge", "value": f"{q:.3e} C"},
            {"label": "Particle Mass", "value": f"{m:.3e} kg"},
            {"label": "Peak Speed Reached", "value": f"{float(np.max(speed))*1e-3:.2f} km/s"},
            {"label": "Initial Speed", "value": f"{speed[0]*1e-3:.2f} km/s"},
            {"label": "Energy Conservation Invariant", "value": f"ΔE/E = {e_drift:.2e}"},
            {"label": "Simulation Time Window", "value": f"{t_max*1e9:.2f} ns"},
        ]

        log_lines = [
            "=== 3D ELECTROSTATIC REPORT ===",
            f"Configuration: {cfg} with {len(charges)} source poles",
            f"Test Charge: q = {q:.3e} C, Mass: m = {m:.3e} kg",
            f"Initial Position: [{r0[0]:.3f}, {r0[1]:.3f}, {r0[2]:.3f}] m",
            f"Initial Velocity: [{v0[0]:.2e}, {v0[1]:.2e}, {v0[2]:.2e}] m/s",
            "---------------------------------------",
            f"Duration: {t_max*1e9:.3f} ns across {nt_eval} integration points",
            f"Speed Profile: {speed[0]*1e-3:.2f} km/s -> Max {float(np.max(speed))*1e-3:.2f} km/s",
            f"Conservation Drift: {e_drift:.2e}",
            "Status: 3D electrostatic trajectory & field solved."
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
                "time_ns": (t_eval * 1e9).tolist(),
                "x": rx.tolist(),
                "y": ry.tolist(),
                "z": rz.tolist(),
                "speed": speed.tolist(),
                "potential": potentials.tolist(),
            },
        )
