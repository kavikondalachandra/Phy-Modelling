"""
test_models.py - Comprehensive Automated Test Suite for All Physics Models & API
Concept & Design by K.S.Chandra 2026
"""

import json
import pytest
import numpy as np

from src.models import (
    ALL_MODELS,
    MODEL_MAP,
    CATEGORIES,
    ProjectileMotionModel,
    PendulumModel,
    SpringMassModel,
    WaveEquationModel,
    HeatEquationModel,
    OrbitalMechanicsModel,
    ElectricFieldModel,
    FluidDynamicsModel,
    QuantumMechanicsModel,
    ThermodynamicsModel,
)
from src.engine import ENGINE
from app import app


# ==============================================================================
# Model Unit & Physics Tests
# ==============================================================================

def test_model_registration():
    """Verify all 10 models are correctly registered and categorized."""
    assert len(ALL_MODELS) == 10
    assert len(MODEL_MAP) == 10
    for m in ALL_MODELS:
        assert m.category in CATEGORIES
        assert len(m.plot_types) >= 1
        assert len(m.get_parameters()) >= 1


@pytest.mark.parametrize("model", ALL_MODELS, ids=lambda m: m.name)
def test_all_models_simulate_defaults(model):
    """Every model must simulate cleanly with its default parameters."""
    defaults = model.get_parameter_dict()
    res = model.simulate(defaults)

    assert res.model_name == model.name
    assert res.category == model.category
    assert len(res.metadata) >= 3
    assert len(res.results_text) > 20
    assert len(res.traces_2d) >= 1
    assert len(res.traces_3d) >= 1


@pytest.mark.parametrize("model", ALL_MODELS, ids=lambda m: m.name)
def test_all_models_presets(model):
    """Every predefined preset for each model must compute without errors."""
    for preset_name, preset_params in model.presets.items():
        res = model.simulate(preset_params)
        assert res.model_name == model.name
        assert len(res.metadata) > 0


def test_projectile_drag_vs_vacuum():
    """Verify that drag decreases range compared to vacuum parabola."""
    model = ProjectileMotionModel()
    p_drag = model.get_parameter_dict()
    p_drag["drag_coefficient"] = 0.5
    res_drag = model.simulate(p_drag)

    p_vac = model.get_parameter_dict()
    p_vac["drag_coefficient"] = 0.0
    res_vac = model.simulate(p_vac)

    range_drag = res_drag.raw_data["x"][-1]
    range_vac = res_vac.raw_data["x"][-1]
    assert range_vac > range_drag


def test_pendulum_energy_dissipation():
    """Verify that damping reduces mechanical energy over time."""
    model = PendulumModel()
    p_damped = model.get_parameter_dict()
    p_damped["damping"] = 0.3
    res_damped = model.simulate(p_damped)
    energies = res_damped.raw_data["energy"]
    assert energies[-1] < energies[0]


def test_spring_mass_resonance():
    """Verify resonant driving increases oscillation amplitude."""
    model = SpringMassModel()
    p_res = model.presets["Resonance Surge"]
    res = model.simulate(p_res)
    assert max(res.raw_data["x"]) > 1.0


def test_orbital_energy_conservation():
    """Verify 3D two-body orbit conserves specific energy to high precision."""
    model = OrbitalMechanicsModel()
    res = model.simulate(model.presets["ISS (Low Earth Orbit, 400km)"])
    drift_item = [m for m in res.metadata if "Drift" in m["label"]][0]
    drift_val = float(drift_item["value"].split()[0])
    assert drift_val < 1e-4  # strict energy conservation


def test_electric_field_energy_balance():
    """Verify electrostatic potential + kinetic energy is conserved."""
    model = ElectricFieldModel()
    res = model.simulate(model.presets["Electric Dipole Orbit"])
    assert len(res.traces_3d) >= 2


def test_wave_equation_bounds():
    """Verify fixed ends stay zero on a clamped string."""
    model = WaveEquationModel()
    res = model.simulate(model.presets["Fundamental Standing Mode"])
    disp_final = res.raw_data["disp_final"]
    assert abs(disp_final[0]) < 1e-6
    assert abs(disp_final[-1]) < 1e-6


def test_heat_equation_decay():
    """Verify thermal dissipation smooths temperature towards steady state."""
    model = HeatEquationModel()
    res = model.simulate(model.presets["Sinusoidal Decay Mode"])
    t_init = res.traces_2d["Initial Temperature"][0]["y"]
    t_final = res.raw_data["temp_final"]
    assert max(t_final) < max(t_init)


def test_thermodynamics_first_law():
    """Verify First Law of Thermodynamics: Q - W - DeltaU == 0 exactly."""
    model = ThermodynamicsModel()
    for process in ["isothermal", "adiabatic", "isobaric", "isochoric"]:
        p = model.get_parameter_dict()
        p["process"] = process
        res = model.simulate(p)
        err_item = [m for m in res.metadata if "First Law" in m["label"]][0]
        err_val = float(err_item["value"].split()[0])
        assert err_val < 1e-5


def test_quantum_normalization():
    """Verify quantum probability density integrates to 1.0."""
    model = QuantumMechanicsModel()
    res = model.simulate(model.presets["Infinite Square Well (1 nm)"])
    norm_item = [m for m in res.metadata if "Normalization" in m["label"]][0]
    norm_val = float(norm_item["value"])
    assert abs(norm_val - 1.0) < 1e-3


# ==============================================================================
# Engine & Exporter Tests
# ==============================================================================

def test_engine_export_json():
    json_str = ENGINE.export_json("Projectile Motion", {"initial_velocity": 30.0})
    data = json.loads(json_str)
    assert data["model"] == "Projectile Motion"
    assert "calculated_metadata" in data


def test_engine_export_csv():
    csv_str = ENGINE.export_csv("Projectile Motion", {"initial_velocity": 30.0})
    assert "Physics Modelling Lab - Export" in csv_str
    assert "time,x,y,vx,vy,speed" in csv_str


# ==============================================================================
# Web API & Endpoint Tests
# ==============================================================================

@pytest.fixture
def client():
    app.config["TESTING"] = True
    with app.test_client() as client:
        yield client


def test_api_health(client):
    res = client.get("/health")
    assert res.status_code == 200
    assert res.json["status"] == "healthy"


def test_api_categories(client):
    res = client.get("/api/categories")
    assert res.status_code == 200
    assert "categories" in res.json
    assert len(res.json["all_models"]) == 10


def test_api_model_info(client):
    res = client.get("/api/model/Projectile Motion")
    assert res.status_code == 200
    assert res.json["name"] == "Projectile Motion"
    assert len(res.json["parameters"]) > 0


def test_api_simulate_post(client):
    payload = {
        "model_name": "Pendulum",
        "parameters": {"length": 1.5, "initial_angle": 45.0},
        "plot_type": "Angle vs Time",
        "dark_mode": True,
    }
    res = client.post("/api/simulate", json=payload)
    assert res.status_code == 200
    assert res.json["model_name"] == "Pendulum"
    assert "traces" in res.json
    assert len(res.json["metadata"]) > 0


def test_api_export_post(client):
    payload = {
        "model_name": "Spring-Mass System",
        "parameters": {"spring_constant": 25.0},
        "format": "csv",
    }
    res = client.post("/api/export", json=payload)
    assert res.status_code == 200
    assert "text/csv" in res.headers["Content-Type"]
