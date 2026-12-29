"""
WaveEquation.jl - 1D wave equation simulation
"""
module WaveEquation

using ..PhysicsModels
using DifferentialEquations, LinearAlgebra, Statistics
using Plots, PlotlyJS, PlotlyBase
using JSON3

const WAVE_PARAMS = create_parameters(
    "Wave Equation",
    "Simulates 1D wave equation on a string",
    Dict(
        "length" => "String length (m)",
        "wave_speed" => "Wave speed (m/s)",
        "initial_displacement" => "Initial displacement function",
        "initial_velocity" => "Initial velocity function",
        "boundary_condition" => "Boundary condition type",
        "nx" => "Number of spatial points",
        "t_max" => "Maximum simulation time (s)"
    ),
    Dict(
        "length" => "m",
        "wave_speed" => "m/s",
        "initial_displacement" => "-",
        "initial_velocity" => "-",
        "boundary_condition" => "-",
        "nx" => "-",
        "t_max" => "s"
    ),
    Dict(
        "length" => 1.0,
        "wave_speed" => 1.0,
        "initial_displacement" => "sin(pi*x)",
        "initial_velocity" => "0",
        "boundary_condition" => "fixed",
        "nx" => 100,
        "t_max" => 5.0
    ),
    Dict(
        "length" => (0.1, 10.0),
        "wave_speed" => (0.1, 10.0),
        "initial_displacement" => (nothing, nothing),
        "initial_velocity" => (nothing, nothing),
        "boundary_condition" => (nothing, nothing),
        "nx" => (10, 500),
        "t_max" => (0.1, 50.0)
    )
)

function wave_1d_ode!(du, u, p, t)
    nx, c, dx = p
    for i in 2:nx-1
        du[i] = u[i + nx]
        du[i + nx] = c^2 * (u[i+1] - 2*u[i] + u[i-1]) / dx^2
    end
    du[1] = 0.0
    du[1+nx] = 0.0
    du[nx] = 0.0
    du[nx+nx] = 0.0
end

function simulate(params::Dict{String, Any})
    L = params["length"]
    c = params["wave_speed"]
    init_disp = params["initial_displacement"]
    init_vel = params["initial_velocity"]
    nx = Int(params["nx"])
    t_max = params["t_max"]
    
    dx = L / (nx - 1)
    x = range(0, L, length=nx)
    
    if init_disp == "sin(pi*x)"
        u0_disp = sin.(pi .* x)
    elseif init_disp == "gaussian"
        u0_disp = exp.(-100 * (x .- L/2).^2)
    elseif init_disp == "triangle"
        u0_disp = min.(x, L .- x) * 2 / L
    else
        u0_disp = zeros(nx)
    end
    
    if init_vel == "0"
        u0_vel = zeros(nx)
    elseif init_vel == "gaussian"
        u0_vel = exp.(-100 * (x .- L/2).^2)
    else
        u0_vel = zeros(nx)
    end
    
    u0 = vcat(u0_disp, u0_vel)
    p = (nx, c, dx)
    
    prob = ODEProblem(wave_1d_ode!, u0, (0.0, t_max), p)
    sol = solve(prob, Tsit5(), reltol=1e-6, abstol=1e-9, saveat=t_max/200)
    
    t_vec = sol.t
    nt = length(t_vec)
    
    disp = zeros(nx, nt)
    vel = zeros(nx, nt)
    for i in 1:nt
        disp[:, i] = sol.u[i][1:nx]
        vel[:, i] = sol.u[i][nx+1:2*nx]
    end
    
    frames = []
    for i in 1:min(nt, 50)
        idx = round(Int, i * nt / 50)
        t_val = round(t_vec[idx], digits=2)
        push!(frames, Dict(
            "x" => collect(x),
            "y" => disp[:, idx],
            "type" => "scatter",
            "mode" => "lines",
            "name" => "t=" * string(t_val) * "s",
            "line" => Dict("color" => "blue", "width" => 2)
        ))
    end
    
    plot_data = Dict(
        "animation_frames" => frames,
        "space_time" => Dict(
            "x" => collect(t_vec),
            "y" => collect(x),
            "z" => [disp[i, :] for i in 1:nx],
            "type" => "heatmap",
            "colorscale" => "RdBu"
        ),
        "initial_shape" => Dict(
            "x" => collect(x),
            "y" => u0_disp,
            "type" => "scatter",
            "mode" => "lines",
            "name" => "Initial",
            "line" => Dict("color" => "red", "width" => 2)
        )
    )
    
    metadata = Dict(
        "length" => L,
        "wave_speed" => c,
        "nx" => nx,
        "t_max" => t_max,
        "initial_displacement" => init_disp
    )
    
    states = hcat(disp[:], vel[:])
    
    return SimulationResult(
        "Wave Equation",
        WAVE_PARAMS,
        t_vec,
        states,
        metadata,
        plot_data
    )
end

export WAVE_PARAMS, simulate

end # module
