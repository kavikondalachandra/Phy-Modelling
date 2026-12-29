"""
HeatEquation.jl - 1D heat equation simulation
"""
module HeatEquation

using ..PhysicsModels
using DifferentialEquations, LinearAlgebra, Statistics
using Plots, PlotlyJS, PlotlyBase
using JSON3

const HEAT_PARAMS = create_parameters(
    "Heat Equation",
    "Simulates 1D heat diffusion",
    Dict(
        "length" => "Rod length (m)",
        "thermal_diffusivity" => "Thermal diffusivity (m^2/s)",
        "initial_temperature" => "Initial temperature distribution",
        "boundary_left" => "Left boundary temperature (C)",
        "boundary_right" => "Right boundary temperature (C)",
        "nx" => "Number of spatial points",
        "t_max" => "Maximum simulation time (s)"
    ),
    Dict(
        "length" => "m",
        "thermal_diffusivity" => "m^2/s",
        "initial_temperature" => "-",
        "boundary_left" => "C",
        "boundary_right" => "C",
        "nx" => "-",
        "t_max" => "s"
    ),
    Dict(
        "length" => 1.0,
        "thermal_diffusivity" => 0.01,
        "initial_temperature" => "sin(pi*x)",
        "boundary_left" => 0.0,
        "boundary_right" => 0.0,
        "nx" => 100,
        "t_max" => 2.0
    ),
    Dict(
        "length" => (0.1, 10.0),
        "thermal_diffusivity" => (0.0001, 1.0),
        "initial_temperature" => (nothing, nothing),
        "boundary_left" => (-100.0, 100.0),
        "boundary_right" => (-100.0, 100.0),
        "nx" => (10, 500),
        "t_max" => (0.1, 50.0)
    )
)

function heat_1d_ode!(du, u, p, t)
    nx, alpha, dx = p
    for i in 2:nx-1
        du[i] = alpha * (u[i+1] - 2*u[i] + u[i-1]) / dx^2
    end
    # Boundary conditions (Dirichlet) - fixed temperatures
    du[1] = 0.0
    du[nx] = 0.0
end

function simulate(params::Dict{String, Any})
    L = params["length"]
    alpha = params["thermal_diffusivity"]
    init_temp = params["initial_temperature"]
    T_left = params["boundary_left"]
    T_right = params["boundary_right"]
    nx = Int(params["nx"])
    t_max = params["t_max"]
    
    dx = L / (nx - 1)
    x = range(0, L, length=nx)
    
    if init_temp == "sin(pi*x)"
        u0 = sin.(pi .* x)
    elseif init_temp == "gaussian"
        u0 = 100 * exp.(-100 * (x .- L/2).^2)
    elseif init_temp == "step"
        u0 = (x .< L/2) .* 100.0
    elseif init_temp == "uniform"
        u0 = fill(100.0, nx)
    else
        u0 = zeros(nx)
    end
    
    # Apply boundary conditions
    u0[1] = T_left
    u0[end] = T_right
    
    p = (nx, alpha, dx)
    
    prob = ODEProblem(heat_1d_ode!, u0, (0.0, t_max), p)
    sol = solve(prob, Tsit5(), reltol=1e-6, abstol=1e-9, saveat=t_max/200)
    
    t_vec = sol.t
    nt = length(t_vec)
    
    temp = zeros(nx, nt)
    for i in 1:nt
        temp[:, i] = sol.u[i]
    end
    
    frames = []
    for i in 1:min(nt, 50)
        idx = round(Int, i * nt / 50)
        t_val = round(t_vec[idx], digits=2)
        push!(frames, Dict(
            "x" => collect(x),
            "y" => temp[:, idx],
            "type" => "scatter",
            "mode" => "lines",
            "name" => "t=" * string(t_val) * "s",
            "line" => Dict("color" => "red", "width" => 2)
        ))
    end
    
    plot_data = Dict(
        "animation_frames" => frames,
        "space_time" => Dict(
            "x" => collect(t_vec),
            "y" => collect(x),
            "z" => [temp[i, :] for i in 1:nx],
            "type" => "heatmap",
            "colorscale" => "Hot"
        ),
        "initial_temp" => Dict(
            "x" => collect(x),
            "y" => u0,
            "type" => "scatter",
            "mode" => "lines",
            "name" => "Initial",
            "line" => Dict("color" => "blue", "width" => 2)
        )
    )
    
    metadata = Dict(
        "length" => L,
        "thermal_diffusivity" => alpha,
        "nx" => nx,
        "t_max" => t_max,
        "initial_temperature" => init_temp
    )
    
    states = hcat(temp[:])
    
    return SimulationResult(
        "Heat Equation",
        HEAT_PARAMS,
        t_vec,
        states,
        metadata,
        plot_data
    )
end

export HEAT_PARAMS, simulate

end # module
