"""
base.py - Base classes, parameter definitions, and simulation result contracts
Concept & Design by K.S.Chandra 2026
"""

from dataclasses import dataclass, field
from typing import Any, Dict, List, Optional, Tuple
import numpy as np


@dataclass
class Parameter:
    name: str
    label: str
    description: str
    unit: str
    default: Any
    min_val: Optional[float] = None
    max_val: Optional[float] = None
    step: Optional[float] = None
    param_type: str = "number"  # "number", "integer", "select"
    options: List[str] = field(default_factory=list)

    def validate(self, val: Any) -> Tuple[bool, str]:
        if self.param_type in ("number", "integer"):
            try:
                num = float(val)
                if self.min_val is not None and num < self.min_val:
                    return False, f"{self.label} ({num}) is less than minimum ({self.min_val})"
                if self.max_val is not None and num > self.max_val:
                    return False, f"{self.label} ({num}) exceeds maximum ({self.max_val})"
                return True, "OK"
            except (ValueError, TypeError):
                return False, f"{self.label} must be a valid number"
        elif self.param_type == "select":
            if str(val) not in self.options:
                return False, f"Invalid option '{val}' for {self.label}. Allowed: {self.options}"
            return True, "OK"
        return True, "OK"

    def to_dict(self) -> Dict[str, Any]:
        return {
            "name": self.name,
            "label": self.label,
            "description": self.description,
            "unit": self.unit,
            "default": self.default,
            "min": self.min_val,
            "max": self.max_val,
            "step": self.step,
            "param_type": self.param_type,
            "options": self.options,
        }


@dataclass
class SimulationResult:
    model_name: str
    category: str
    parameters: Dict[str, Any]
    time_points: List[float]
    traces_2d: Dict[str, List[Dict[str, Any]]]  # plot_type -> list of plotly traces
    traces_3d: List[Dict[str, Any]]
    animation_frames: List[Dict[str, Any]]  # frames for time playback
    metadata: List[Dict[str, Any]]  # key-value pairs of calculated scientific quantities
    results_text: str  # human-readable diagnostic log
    raw_data: Dict[str, Any] = field(default_factory=dict)

    def to_dict(self) -> Dict[str, Any]:
        return {
            "model_name": self.model_name,
            "category": self.category,
            "parameters": self.parameters,
            "time_points": self.time_points,
            "traces_2d": self.traces_2d,
            "traces_3d": self.traces_3d,
            "animation_frames": self.animation_frames,
            "has_animation": len(self.animation_frames) > 0,
            "metadata": self.metadata,
            "results_text": self.results_text,
            "raw_data": self.raw_data,
        }


class BasePhysicsModel:
    name: str = ""
    category: str = ""
    icon: str = "science"
    description: str = ""
    plot_types: List[str] = []
    presets: Dict[str, Dict[str, Any]] = {}
    theory: Dict[str, str] = {}

    def get_parameters(self) -> List[Parameter]:
        raise NotImplementedError

    def get_parameter_dict(self) -> Dict[str, Any]:
        return {p.name: p.default for p in self.get_parameters()}

    def validate_params(self, params: Dict[str, Any]) -> Tuple[bool, str]:
        for p in self.get_parameters():
            val = params.get(p.name, p.default)
            valid, msg = p.validate(val)
            if not valid:
                return False, msg
        return True, "OK"

    def simulate(self, params: Dict[str, Any]) -> SimulationResult:
        raise NotImplementedError

    def get_model_info(self) -> Dict[str, Any]:
        return {
            "name": self.name,
            "category": self.category,
            "icon": self.icon,
            "description": self.description,
            "plot_types": self.plot_types,
            "presets": self.presets,
            "theory": self.theory,
            "parameters": [p.to_dict() for p in self.get_parameters()],
        }
