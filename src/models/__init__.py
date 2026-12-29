"""
models package - All 10 physics models and registry
Concept & Design by K.S.Chandra 2026
"""

from .base import BasePhysicsModel, Parameter, SimulationResult
from .projectile import ProjectileMotionModel
from .pendulum import PendulumModel
from .spring_mass import SpringMassModel
from .wave_equation import WaveEquationModel
from .heat_equation import HeatEquationModel
from .orbital import OrbitalMechanicsModel
from .electric_field import ElectricFieldModel
from .fluid_dynamics import FluidDynamicsModel
from .quantum import QuantumMechanicsModel
from .thermodynamics import ThermodynamicsModel

ALL_MODELS: list[BasePhysicsModel] = [
    ProjectileMotionModel(),
    PendulumModel(),
    SpringMassModel(),
    WaveEquationModel(),
    HeatEquationModel(),
    OrbitalMechanicsModel(),
    ElectricFieldModel(),
    FluidDynamicsModel(),
    QuantumMechanicsModel(),
    ThermodynamicsModel(),
]

MODEL_MAP: dict[str, BasePhysicsModel] = {m.name: m for m in ALL_MODELS}

CATEGORIES: list[str] = [
    "Mechanics",
    "Waves",
    "Thermodynamics",
    "Astrophysics",
    "Electromagnetism",
    "Fluid Dynamics",
    "Quantum",
]

__all__ = [
    "BasePhysicsModel",
    "Parameter",
    "SimulationResult",
    "ProjectileMotionModel",
    "PendulumModel",
    "SpringMassModel",
    "WaveEquationModel",
    "HeatEquationModel",
    "OrbitalMechanicsModel",
    "ElectricFieldModel",
    "FluidDynamicsModel",
    "QuantumMechanicsModel",
    "ThermodynamicsModel",
    "ALL_MODELS",
    "MODEL_MAP",
    "CATEGORIES",
]
