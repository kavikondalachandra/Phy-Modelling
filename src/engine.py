"""
engine.py - Simulation orchestration engine, layout builder, and data exporter
Concept & Design by K.S.Chandra 2026
"""

from datetime import datetime
import io
import json
import csv
from typing import Any, Dict, List, Optional
from .models import MODEL_MAP, CATEGORIES, BasePhysicsModel, SimulationResult


class PhysicsEngine:
    def __init__(self):
        self.models = MODEL_MAP

    def get_categories(self) -> Dict[str, Any]:
        categorized = {}
        for cat in CATEGORIES:
            categorized[cat] = [
                {"name": m.name, "icon": m.icon, "description": m.description}
                for m in self.models.values()
                if m.category == cat
            ]
        return {
            "categories": CATEGORIES,
            "models_by_category": categorized,
            "all_models": [
                {
                    "name": m.name,
                    "category": m.category,
                    "icon": m.icon,
                    "description": m.description,
                }
                for m in self.models.values()
            ],
        }

    def get_model(self, name: str) -> Optional[BasePhysicsModel]:
        return self.models.get(name)

    def get_model_info(self, name: str) -> Dict[str, Any]:
        model = self.get_model(name)
        if not model:
            raise ValueError(f"Model '{name}' not found")
        return model.get_model_info()

    def run_simulation(
        self,
        name: str,
        params: Optional[Dict[str, Any]] = None,
        plot_type: Optional[str] = None,
        dark_mode: bool = True,
    ) -> Dict[str, Any]:
        model = self.get_model(name)
        if not model:
            raise ValueError(f"Physics model '{name}' not found")

        # Fallback to default parameters if none or partial provided
        defaults = model.get_parameter_dict()
        if params is None:
            params = defaults
        else:
            merged = defaults.copy()
            merged.update(params)
            params = merged

        # Validate parameters
        valid, msg = model.validate_params(params)
        if not valid:
            raise ValueError(f"Parameter validation failed: {msg}")

        # Run simulation
        result: SimulationResult = model.simulate(params)

        # Selected plot type
        available_plots = model.plot_types
        if not plot_type or plot_type not in available_plots:
            plot_type = available_plots[0]

        # Traces for the selected 2D plot view
        active_traces = result.traces_2d.get(plot_type, [])

        # Color schemes matching cosmic slate dark or clean modern light
        paper_bg = "#070e1c" if dark_mode else "#ffffff"
        plot_bg = "#0a1428" if dark_mode else "#f8fafc"
        font_color = "#f8fafc" if dark_mode else "#0f172a"
        grid_color = "rgba(148, 163, 184, 0.15)" if dark_mode else "rgba(100, 116, 139, 0.15)"

        layout_2d = {
            "title": {"text": f"{model.name} — {plot_type}", "font": {"size": 16, "color": font_color}},
            "paper_bgcolor": paper_bg,
            "plot_bgcolor": plot_bg,
            "font": {"color": font_color, "family": "Inter, system-ui, sans-serif"},
            "xaxis": {
                "gridcolor": grid_color,
                "zerolinecolor": grid_color,
                "showline": True,
                "linecolor": grid_color,
            },
            "yaxis": {
                "gridcolor": grid_color,
                "zerolinecolor": grid_color,
                "showline": True,
                "linecolor": grid_color,
            },
            "margin": {"l": 55, "r": 25, "t": 45, "b": 45},
            "legend": {
                "bgcolor": "rgba(7, 14, 28, 0.75)" if dark_mode else "rgba(255, 255, 255, 0.85)",
                "bordercolor": grid_color,
                "borderwidth": 1,
            },
            "autosize": True,
        }

        layout_3d = {
            "title": {"text": f"{model.name} — 3D Spatial & Vector Field View", "font": {"size": 16, "color": font_color}},
            "paper_bgcolor": paper_bg,
            "plot_bgcolor": plot_bg,
            "font": {"color": font_color, "family": "Inter, system-ui, sans-serif"},
            "scene": {
                "bgcolor": plot_bg,
                "xaxis": {"gridcolor": grid_color, "zerolinecolor": grid_color, "backgroundcolor": plot_bg},
                "yaxis": {"gridcolor": grid_color, "zerolinecolor": grid_color, "backgroundcolor": plot_bg},
                "zaxis": {"gridcolor": grid_color, "zerolinecolor": grid_color, "backgroundcolor": plot_bg},
                "camera": {"eye": {"x": 1.5, "y": 1.5, "z": 1.2}},
            },
            "margin": {"l": 10, "r": 10, "t": 40, "b": 10},
            "autosize": True,
        }

        return {
            "model_name": model.name,
            "category": model.category,
            "plot_types": available_plots,
            "selected_plot_type": plot_type,
            "traces": active_traces,
            "layout": layout_2d,
            "traces_3d": result.traces_3d,
            "layout_3d": layout_3d,
            "all_traces_2d": result.traces_2d,
            "animation_frames": result.animation_frames,
            "has_animation": len(result.animation_frames) > 0,
            "metadata": result.metadata,
            "results_text": result.results_text,
            "parameters": params,
        }

    def export_json(self, name: str, params: Dict[str, Any]) -> str:
        model = self.get_model(name)
        if not model:
            raise ValueError(f"Model '{name}' not found")

        result = model.simulate(params)
        export_dict = {
            "app": "Physics Modelling Lab",
            "concept_and_design": "K.S.Chandra 2026",
            "author_contact": "kavikondalaschandra@gmail.com",
            "model": model.name,
            "category": model.category,
            "timestamp": datetime.now().isoformat(),
            "citations_and_sources": "Refer to README.md and application citations modal for complete literature references.",
            "parameters": params,
            "calculated_metadata": result.metadata,
            "diagnostic_summary": result.results_text,
            "raw_data": result.raw_data,
        }
        return json.dumps(export_dict, indent=2)

    def export_csv(self, name: str, params: Dict[str, Any]) -> str:
        model = self.get_model(name)
        if not model:
            raise ValueError(f"Model '{name}' not found")

        result = model.simulate(params)
        raw = result.raw_data
        output = io.StringIO()
        writer = csv.writer(output)

        writer.writerow(["# Physics Modelling Lab - Export"])
        writer.writerow(["# Concept & Design by K.S.Chandra 2026"])
        writer.writerow(["# Contact", "kavikondalaschandra@gmail.com"])
        writer.writerow(["# Model", model.name])
        writer.writerow(["# Category", model.category])
        writer.writerow(["# Timestamp", datetime.now().isoformat()])
        writer.writerow([])

        # Parameters block
        writer.writerow(["# Parameters"])
        for k, v in params.items():
            writer.writerow([f"# {k}", v])
        writer.writerow([])

        # Metadata block
        writer.writerow(["# Calculated Metrics"])
        for item in result.metadata:
            writer.writerow([f"# {item['label']}", item["value"]])
        writer.writerow([])

        # Column tabular data if arrays exist in raw_data
        array_keys = [k for k, v in raw.items() if isinstance(v, list) and len(v) > 0]
        if array_keys:
            writer.writerow(array_keys)
            min_len = min(len(raw[k]) for k in array_keys)
            for i in range(min_len):
                writer.writerow([raw[k][i] for k in array_keys])

        return output.getvalue()


# Global Singleton Engine
ENGINE = PhysicsEngine()
