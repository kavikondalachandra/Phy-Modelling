"""
PhysicsModelling.jl - A comprehensive physics modelling application
Concept & Design by K.S.Chandra 2026
"""
module PhysicsModelling

using Genie, GenieFramework
using Stipple, StippleUI, StipplePlotly
using DifferentialEquations, LinearAlgebra, Statistics
using JSON3, YAML, Dates, Printf

# Include physics models
include("models/PhysicsModels.jl")
include("models/ProjectileMotion.jl")
include("models/Pendulum.jl")
include("models/SpringMass.jl")
include("models/WaveEquation.jl")
include("models/HeatEquation.jl")
include("models/OrbitalMechanics.jl")
include("models/ElectricField.jl")
include("models/FluidDynamics.jl")
include("models/QuantumMechanics.jl")
include("models/Thermodynamics.jl")

# Include UI submodules
include("ui/PhysicsUI.jl")
include("ui/ParameterPanel.jl")
include("ui/SimulationController.jl")
include("ui/PlotPanel.jl")
include("ui/Panel3D.jl")
include("ui/ResultsPanel.jl")

# Re-export from submodules
using .PhysicsModels
using .ProjectileMotion
using .Pendulum
using .SpringMass
using .WaveEquation
using .HeatEquation
using .OrbitalMechanics
using .ElectricField
using .FluidDynamics
using .QuantumMechanics
using .Thermodynamics

using .PhysicsUI
using .ParameterPanel
using .SimulationController
using .PlotPanel
using .Panel3D
using .ResultsPanel

# Include main GenieFramework app
include("app.jl")

export run_app, launch_app, ui, is_port_free
export PhysicsModels, ProjectileMotion, Pendulum, SpringMass, WaveEquation, HeatEquation
export OrbitalMechanics, ElectricField, FluidDynamics, QuantumMechanics, Thermodynamics
export PhysicsUI, ParameterPanel, SimulationController, PlotPanel, Panel3D, ResultsPanel

end # module
