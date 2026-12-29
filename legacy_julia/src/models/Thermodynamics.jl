"""
Thermodynamics.jl - Basic thermodynamics simulations
"""
module Thermodynamics

using ..PhysicsModels
using DifferentialEquations, LinearAlgebra, Statistics
using Plots, PlotlyJS, PlotlyBase
using JSON3

const THERMO_PARAMS = create_parameters(
    "Thermodynamics",
    "Simulates thermodynamic processes",
    Dict(
        "process" => "Thermodynamic process type",
        "n_moles" => "Number of moles",
        "initial_pressure" => "Initial pressure (Pa)",
        "initial_volume" => "Initial volume (m^3)",
        "initial_temperature" => "Initial temperature (K)",
        "gamma" => "Heat capacity ratio (Cp/Cv)",
        "final_volume" => "Final volume (m^3)",
        "steps" => "Number of steps"
    ),
    Dict(
        "process" => "-",
        "n_moles" => "mol",
        "initial_pressure" => "Pa",
        "initial_volume" => "m^3",
        "initial_temperature" => "K",
        "gamma" => "-",
        "final_volume" => "m^3",
        "steps" => "-"
    ),
    Dict(
        "process" => "isothermal",
        "n_moles" => 1.0,
        "initial_pressure" => 101325.0,
        "initial_volume" => 0.0224,
        "initial_temperature" => 273.15,
        "gamma" => 1.4,
        "final_volume" => 0.0448,
        "steps" => 100
    ),
    Dict(
        "process" => (nothing, nothing),
        "n_moles" => (0.1, 10.0),
        "initial_pressure" => (1000.0, 1e7),
        "initial_volume" => (1e-4, 1.0),
        "initial_temperature" => (100.0, 1000.0),
        "gamma" => (1.0, 2.0),
        "final_volume" => (1e-4, 1.0),
        "steps" => (10, 1000)
    )
)

const R_GAS = 8.314462618

function simulate(params::Dict{String, Any})
    process = params["process"]
    n = params["n_moles"]
    P1 = params["initial_pressure"]
    V1 = params["initial_volume"]
    T1 = params["initial_temperature"]
    gamma = params["gamma"]
    V2 = params["final_volume"]
    steps = Int(params["steps"])
    
    V = collect(range(V1, V2, length=steps))
    
    P = zeros(steps)
    T = zeros(steps)
    W = zeros(steps)  # Work
    Q = zeros(steps)  # Heat
    dU = zeros(steps) # Internal energy change
    S = zeros(steps)  # Entropy
    
    if process == "isothermal"
        # Isothermal: T = constant, PV = nRT
        T .= T1
        P = n * R_GAS * T1 ./ V
        # Work: W = nRT ln(V2/V1)
        W = n * R_GAS * T1 .* log.(V ./ V1)
        Q = W  # For isothermal ideal gas
        dU .= 0.0
        S = n * R_GAS .* log.(V ./ V1)
        
    elseif process == "adiabatic"
        # Adiabatic: PV^gamma = constant, Q = 0
        C = P1 * V1^gamma
        P = C ./ V.^gamma
        T = (P .* V) ./ (n * R_GAS)
        W = (P1*V1 .- P .* V) ./ (gamma - 1)
        Q .= 0.0
        dU = -W
        S .= 0.0
        
    elseif process == "isobaric"
        # Isobaric: P = constant
        P .= P1
        T = P1 .* V / (n * R_GAS)
        W = P1 .* (V .- V1)
        dU = n * (R_GAS / (gamma - 1)) .* (T .- T1)
        Q = dU + W
        S = n * (R_GAS * gamma / (gamma - 1)) .* log.(T ./ T1)
        
    elseif process == "isochoric"
        # Isochoric: V = constant
        V .= V1
        T = collect(range(T1, T1 * (V2/V1)^(gamma-1), length=steps))
        P = n * R_GAS .* T ./ V1
        W .= 0.0
        dU = n * (R_GAS / (gamma - 1)) .* (T .- T1)
        Q = dU
        S = n * (R_GAS / (gamma - 1)) .* log.(T ./ T1)
    end
    
    # PV diagram
    plot_data = Dict(
        "pv_diagram" => Dict(
            "x" => V, "y" => P,
            "type" => "scatter", "mode" => "lines+markers",
            "name" => "PV Diagram", "line" => Dict("color" => "blue", "width" => 2)
        ),
        "pressure" => Dict(
            "x" => V, "y" => P,
            "type" => "scatter", "mode" => "lines",
            "name" => "Pressure (Pa)", "line" => Dict("color" => "red", "width" => 2)
        ),
        "temperature" => Dict(
            "x" => V, "y" => T,
            "type" => "scatter", "mode" => "lines",
            "name" => "Temperature (K)", "line" => Dict("color" => "orange", "width" => 2)
        ),
        "work_heat" => Dict(
            "x" => V, "y" => W,
            "type" => "scatter", "mode" => "lines",
            "name" => "Work (J)", "line" => Dict("color" => "green", "width" => 2)
        ),
        "entropy" => Dict(
            "x" => V, "y" => S,
            "type" => "scatter", "mode" => "lines",
            "name" => "Entropy (J/K)", "line" => Dict("color" => "purple", "width" => 2)
        )
    )
    
    metadata = Dict(
        "process" => process,
        "work_done" => W[end],
        "heat_transfer" => Q[end],
        "internal_energy_change" => dU[end],
        "entropy_change" => S[end],
        "initial_state" => Dict("P" => P1, "V" => V1, "T" => T1),
        "final_state" => Dict("P" => P[end], "V" => V2, "T" => T[end])
    )
    
    states = hcat(P, T, W, Q, dU, S)
    
    return SimulationResult(
        "Thermodynamics",
        THERMO_PARAMS,
        collect(V),
        states,
        metadata,
        plot_data
    )
end

export THERMO_PARAMS, simulate

end # module
