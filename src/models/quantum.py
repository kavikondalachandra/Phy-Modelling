"""
quantum.py - 1D Time-dependent and stationary Schrödinger equation
Concept & Design by K.S.Chandra 2026
"""

import math
from typing import Any, Dict, List
import numpy as np
from scipy.linalg import eigh

from .base import BasePhysicsModel, Parameter, SimulationResult


class QuantumMechanicsModel(BasePhysicsModel):
    name = "Quantum Mechanics"
    category = "Quantum"
    icon = "science"
    description = "Solves 1D stationary & time-dependent Schrödinger equation, eigenenergies, wavepackets, and quantum tunneling."

    plot_types = [
        "Probability Density |ψ|²",
        "Wavefunction Re(ψ) & Im(ψ)",
        "Energy Levels (First 20)",
        "Space-Time Probability Heatmap",
    ]

    presets = {
        "Infinite Square Well (1 nm)": {
            "system": "particle_in_box",
            "potential": "infinite_well",
            "initial_state": "ground_state",
            "mass": 9.109e-31,
            "hbar": 1.054571817e-34,
            "nx": 200,
            "x_min": 0.0,
            "x_max": 1.0e-9,
            "t_max": 2.0e-15,
        },
        "Harmonic Oscillator (Stationary)": {
            "system": "harmonic_oscillator",
            "potential": "harmonic",
            "initial_state": "ground_state",
            "mass": 9.109e-31,
            "hbar": 1.054571817e-34,
            "nx": 220,
            "x_min": -1.0e-9,
            "x_max": 1.0e-9,
            "t_max": 3.0e-15,
        },
        "Coherent Quantum Beating (Superposition)": {
            "system": "particle_in_box",
            "potential": "infinite_well",
            "initial_state": "superposition_1_2",
            "mass": 9.109e-31,
            "hbar": 1.054571817e-34,
            "nx": 200,
            "x_min": 0.0,
            "x_max": 1.0e-9,
            "t_max": 4.0e-15,
        },
        "Double Well Tunneling": {
            "system": "double_well",
            "potential": "double_well",
            "initial_state": "superposition_1_2",
            "mass": 9.109e-31,
            "hbar": 1.054571817e-34,
            "nx": 240,
            "x_min": -1.5e-9,
            "x_max": 1.5e-9,
            "t_max": 6.0e-15,
        },
    }

    theory = {
        "title": "Time-Dependent Schrödinger Equation",
        "equation": r"""
\begin{aligned}
i\hbar \frac{\partial \psi(x,t)}{\partial t} &= \hat{H}\psi(x,t) = \left[-\frac{\hbar^2}{2m}\frac{\partial^2}{\partial x^2} + V(x)\right]\psi(x,t) \\
\hat{H}\phi_n(x) &= E_n \phi_n(x) \quad \text{(Time-Independent Eigenproblem)} \\
\psi(x,t) &= \sum_{n} c_n \phi_n(x) e^{-i E_n t / \hbar} \\
P(x,t) &= |\psi(x,t)|^2, \quad \int |\psi(x,t)|^2 dx = 1
\end{aligned}
""",
        "description": "Stationary states maintain time-invariant probability densities with phase factor $e^{-i E_n t/\\hbar}$. Superpositions of distinct eigenmodes produce dynamic quantum beating and wavepacket oscillation.",
    }

    EV_CONVERSION = 1.602176634e-19  # J per eV

    def get_parameters(self) -> List[Parameter]:
        return [
            Parameter(
                name="system",
                label="Quantum System",
                description="Physical quantum confinement model",
                unit="-",
                default="particle_in_box",
                param_type="select",
                options=["particle_in_box", "harmonic_oscillator", "double_well"],
            ),
            Parameter(
                name="potential",
                label="Potential Well Shape",
                description="Confinement potential profile",
                unit="-",
                default="infinite_well",
                param_type="select",
                options=["infinite_well", "harmonic", "double_well", "free"],
            ),
            Parameter(
                name="initial_state",
                label="Wavefunction State",
                description="Quantum state configuration",
                unit="-",
                default="superposition_1_2",
                param_type="select",
                options=["ground_state", "first_excited", "superposition_1_2"],
            ),
            Parameter(
                name="mass",
                label="Particle Mass (m)",
                description="Inertial mass of quantum particle (electron = 9.109e-31 kg)",
                unit="kg",
                default=9.109e-31,
                min_val=1e-31,
                max_val=1e-25,
                step=1e-31,
            ),
            Parameter(
                name="hbar",
                label="Reduced Planck Constant (ℏ)",
                description="Dirac constant",
                unit="J·s",
                default=1.054571817e-34,
                min_val=1e-35,
                max_val=2e-34,
                step=1e-36,
            ),
            Parameter(
                name="x_min",
                label="Left Coordinate (x_min)",
                description="Left spatial boundary",
                unit="m",
                default=0.0,
                min_val=-5e-9,
                max_val=0.0,
                step=1e-10,
            ),
            Parameter(
                name="x_max",
                label="Right Coordinate (x_max)",
                description="Right spatial boundary",
                unit="m",
                default=1.0e-9,
                min_val=1e-10,
                max_val=5e-9,
                step=1e-10,
            ),
            Parameter(
                name="nx",
                label="Grid Nodes (Nx)",
                description="Spatial finite-difference nodes",
                unit="-",
                default=200,
                min_val=50,
                max_val=400,
                step=25,
                param_type="integer",
            ),
            Parameter(
                name="t_max",
                label="Evolution Time (t_max)",
                description="Time propagation span in seconds",
                unit="s",
                default=3.0e-15,
                min_val=1e-16,
                max_val=1e-13,
                step=1e-16,
            ),
        ]

    def simulate(self, params: Dict[str, Any]) -> SimulationResult:
        sys_type = str(params.get("system", "particle_in_box"))
        pot_type = str(params.get("potential", "infinite_well"))
        init_state = str(params.get("initial_state", "superposition_1_2"))
        m = float(params.get("mass", 9.109e-31))
        hbar = float(params.get("hbar", 1.054571817e-34))
        x_min = float(params.get("x_min", 0.0))
        x_max = float(params.get("x_max", 1.0e-9))
        nx = int(params.get("nx", 200))
        t_max = float(params.get("t_max", 3.0e-15))

        l_box = x_max - x_min
        dx = l_box / (nx - 1)
        x = np.linspace(x_min, x_max, nx)
        x_center = 0.5 * (x_min + x_max)

        # Construct potential energy V(x)
        v = np.zeros(nx)
        if pot_type == "infinite_well":
            v[0] = 1e6 * self.EV_CONVERSION
            v[-1] = 1e6 * self.EV_CONVERSION
        elif pot_type == "harmonic":
            omega_ho = 1.0e15  # rad/s characteristic
            v = 0.5 * m * (omega_ho**2) * ((x - x_center) ** 2)
        elif pot_type == "double_well":
            a_dw = 0.35 * l_box
            v_barrier = 3.0 * self.EV_CONVERSION
            # V(x) = V0 * ((x - xc)^2 - a^2)^2 / a^4
            v = v_barrier * (((x - x_center) ** 2 - a_dw**2) ** 2) / (a_dw**4)
        else:
            v = np.zeros(nx)

        # Tridiagonal Hamiltonian matrix
        # H_ii = hbar^2 / (m * dx^2) + V_i
        # H_i,i±1 = -hbar^2 / (2 * m * dx^2)
        diag = (hbar**2) / (m * dx**2) + v
        off_diag = np.full(nx - 1, -(hbar**2) / (2.0 * m * dx**2))

        # Solve symmetric tridiagonal eigenproblem
        eigvals, eigvecs = eigh(np.diag(diag) + np.diag(off_diag, 1) + np.diag(off_diag, -1))

        # Normalize eigenvectors so that sum(|phi|^2 * dx) == 1
        for i in range(eigvecs.shape[1]):
            norm_fact = math.sqrt(np.sum(eigvecs[:, i] ** 2) * dx)
            if norm_fact > 0:
                eigvecs[:, i] /= norm_fact

        # Initial wavefunction setup
        if init_state == "ground_state":
            c = np.zeros(nx)
            c[0] = 1.0
        elif init_state == "first_excited":
            c = np.zeros(nx)
            c[1] = 1.0
        else:
            # Superposition of ground state and 1st excited state (equal weight)
            c = np.zeros(nx)
            c[0] = 1.0 / math.sqrt(2.0)
            c[1] = 1.0 / math.sqrt(2.0)

        # Time propagation: psi(x, t) = sum_n c_n phi_n(x) exp(-i E_n t / hbar)
        nt_eval = 80
        t_eval = np.linspace(0.0, t_max, nt_eval)
        n_modes = min(30, nx)

        psi_t = np.zeros((nx, nt_eval), dtype=complex)
        for f, t_val in enumerate(t_eval):
            for n in range(n_modes):
                if abs(c[n]) > 1e-12:
                    phase = np.exp(-1j * (eigvals[n] * t_val) / hbar)
                    psi_t[:, f] += c[n] * eigvecs[:, n] * phase

        prob_density = np.abs(psi_t) ** 2
        psi_re = np.real(psi_t)
        psi_im = np.imag(psi_t)

        # Discrete energy levels in eV
        energy_ev = eigvals[:20] / self.EV_CONVERSION
        ground_energy = float(energy_ev[0])
        first_excited = float(energy_ev[1])
        energy_gap_ev = first_excited - ground_energy
        beat_period = (2.0 * math.pi * hbar) / (eigvals[1] - eigvals[0]) if (eigvals[1] > eigvals[0]) else 0.0

        # Scale coordinates to nanometers (nm) for pleasant display
        x_nm = (x * 1e9).tolist()

        # 2D Traces
        traces_2d = {
            "Probability Density |ψ|²": [
                {
                    "x": x_nm,
                    "y": prob_density[:, 0].tolist(),
                    "type": "scatter",
                    "mode": "lines",
                    "name": "|ψ(x, t=0)|²",
                    "line": {"color": "#38bdf8", "width": 3},
                },
                {
                    "x": x_nm,
                    "y": (v / self.EV_CONVERSION * (np.max(prob_density[:, 0]) / max(1e-3, np.max(v / self.EV_CONVERSION)))).tolist(),
                    "type": "scatter",
                    "mode": "lines",
                    "name": "Potential V(x) (Scaled)",
                    "line": {"color": "#64748b", "width": 1.5, "dash": "dot"},
                },
            ],
            "Wavefunction Re(ψ) & Im(ψ)": [
                {
                    "x": x_nm,
                    "y": psi_re[:, 0].tolist(),
                    "type": "scatter",
                    "mode": "lines",
                    "name": "Re(ψ)",
                    "line": {"color": "#f43f5e", "width": 2.5},
                },
                {
                    "x": x_nm,
                    "y": psi_im[:, 0].tolist(),
                    "type": "scatter",
                    "mode": "lines",
                    "name": "Im(ψ)",
                    "line": {"color": "#10b981", "width": 2.5},
                },
            ],
            "Energy Levels (First 20)": [
                {
                    "x": [f"n={i+1}" for i in range(len(energy_ev))],
                    "y": energy_ev.tolist(),
                    "type": "bar",
                    "name": "Quantized Eigenenergies (eV)",
                    "marker": {"color": "#a855f7"},
                },
            ],
            "Space-Time Probability Heatmap": [
                {
                    "x": (t_eval * 1e15).tolist(),
                    "y": x_nm,
                    "z": prob_density.tolist(),
                    "type": "heatmap",
                    "colorscale": "Viridis",
                    "colorbar": {"title": "|ψ(x,t)|² (m⁻¹)"},
                },
            ],
        }

        # 3D Complex Helix of Wavefunction: (x, Re(psi), Im(psi))
        traces_3d = [
            {
                "x": x_nm,
                "y": psi_re[:, 0].tolist(),
                "z": psi_im[:, 0].tolist(),
                "type": "scatter3d",
                "mode": "lines",
                "name": "Complex Wavefunction (x, Re, Im)",
                "line": {"color": "#38bdf8", "width": 5},
            },
        ]

        # Animation frames
        frame_indices = np.linspace(0, nt_eval - 1, 40, dtype=int)
        animation_frames = []
        for idx in frame_indices:
            cur_t = float(t_eval[idx])
            cur_prob = prob_density[:, idx]
            animation_frames.append({
                "frame": int(idx),
                "time": round(cur_t * 1e15, 2),
                "traces": [
                    {
                        "x": x_nm,
                        "y": cur_prob.tolist(),
                        "type": "scatter",
                        "mode": "lines",
                        "name": f"t = {cur_t*1e15:.2f} fs",
                        "line": {"color": "#38bdf8", "width": 3},
                    },
                    {
                        "x": x_nm,
                        "y": psi_re[:, idx].tolist(),
                        "type": "scatter",
                        "mode": "lines",
                        "name": "Re(ψ)",
                        "line": {"color": "#f43f5e", "width": 1.5, "dash": "dash"},
                    },
                ],
                "metrics": {
                    "Time": f"{cur_t*1e15:.2f} fs",
                    "Peak |ψ|²": f"{float(np.max(cur_prob)):.2e} m⁻¹",
                    "Norm ∫|ψ|²dx": f"{float(np.sum(cur_prob)*dx):.5f}",
                },
            })

        metadata = [
            {"label": "Quantum System", "value": sys_type.replace("_", " ").title()},
            {"label": "Ground State Energy (E₁)", "value": f"{ground_energy:.4f} eV"},
            {"label": "1st Excited State (E₂)", "value": f"{first_excited:.4f} eV"},
            {"label": "Transition Energy Gap (ΔE)", "value": f"{energy_gap_ev:.4f} eV"},
            {"label": "Quantum Beat Period", "value": f"{beat_period*1e15:.2f} fs"},
            {"label": "Normalization Invariant", "value": f"{float(np.sum(prob_density[:, 0])*dx):.6f}"},
            {"label": "Confinement Width (L)", "value": f"{l_box*1e9:.2f} nm"},
        ]

        log_lines = [
            "=== 1D SCHRODINGER EQUATION REPORT ===",
            f"Quantum Confinement: {sys_type} with {pot_type} potential",
            f"Active State Mode: {init_state}",
            f"Domain: [{x_min*1e9:.2f}, {x_max*1e9:.2f}] nm ({nx} grid nodes)",
            "---------------------------------------",
            f"E1 (Ground State): {ground_energy:.4f} eV ({eigvals[0]:.3e} J)",
            f"E2 (1st Excited): {first_excited:.4f} eV ({eigvals[1]:.3e} J)",
            f"Energy Separation: Delta E = {energy_gap_ev:.4f} eV",
            f"Coherent Oscillation Period: {beat_period*1e15:.2f} fs",
            "Status: Exact Hermitian diagonalization & unitary time evolution computed."
        ]

        return SimulationResult(
            model_name=self.name,
            category=self.category,
            parameters=params,
            time_points=(t_eval * 1e15).tolist(),
            traces_2d=traces_2d,
            traces_3d=traces_3d,
            animation_frames=animation_frames,
            metadata=metadata,
            results_text="\n".join(log_lines),
            raw_data={
                "x_nm": x_nm,
                "time_fs": (t_eval * 1e15).tolist(),
                "prob_density": prob_density[:, -1].tolist(),
                "energy_ev": energy_ev.tolist(),
            },
        )
