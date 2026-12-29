"""
SpringMass.jl - Spring-mass system simulations
"""
module SpringMass

using ..PhysicsModels
using DifferentialEquations, LinearAlgebra, Statistics
using Plots, PlotlyJS, PlotlyBase
using JSON3

const SPRING_MASS_PARAMS = create_parameters(
    "Spring-Mass System",
    "Simulates spring-mass oscillator with damping and driving force",
    Dict(
        "mass" => "Mass (kg)",
        "spring_constant" => "Spring constant (N/m)",
        "damping" => "Damping coefficient (N·s/m)",
        "initial_displacement" => "Initial displacement (m)",
        "initial_velocity" => "Initial velocity (m/s)",
        "drive_frequency" => "Drive frequency (Hz)",
        "drive_amplitude" => "Drive amplitude (N)"
    ),
    Dict(
        "mass" => "kg",
        "spring_constant" => "N/m",
        "damping" => "N·s/m",
        "initial_displacement" => "m",
        "initial_velocity" => "m/s",
        "drive_frequency" => "Hz",
        "drive_amplitude" => "N"
    ),
    Dict(
        "mass" => 1.0,
        "spring_constant" => 10.0,
        "damping" => 0.1,
        "initial_displacement" => 1.0,
        "initial_velocity" => 0.0,
        "drive_frequency" => 0.0,
        "drive_amplitude" => 0.0
    ),
    Dict(
        "mass" => (0.01, 100.0),
        "spring_constant" => (0.1, 1000.0),
        "damping" => (0.0, 50.0),
        "initial_displacement" => (-10.0, 10.0),
        "initial_velocity" => (-50.0, 50.0),
        "drive_frequency" => (0.0, 20.0),
        "drive_amplitude" => (0.0, 100.0)
    )
)

function spring_mass_ode!(du, u, p, t)
    x, v = u
    m, k, b, w_drive, A_drive = p
    
    F_drive = A_drive * sin(w_drive * t)
    F_spring = -k * x
    F_damping = -b * v
    
    a = (F_spring + F_damping + F_drive) / m
    
    du[1] = v
    du[2] = a
end

function simulate(params::Dict{String, Any})
    m = params["mass"]
    k = params["spring_constant"]
    b = params["damping"]
    x0 = params["initial_displacement"]
    v0 = params["initial_velocity"]
    f_drive = params["drive_frequency"]
    A_drive = params["drive_amplitude"]
    w_drive = 2 * pi * f_drive
    
    u0 = [x0, v0]
    p = (m, k, b, w_drive, A_drive)
    
    # Natural frequency and period
    w0 = sqrt(k / m)
    T0 = 2 * pi / w0
    t_max = max(20.0, 20 * T0)
    tspan = (0.0, t_max)
    
    prob = ODEProblem(spring_mass_ode!, u0, tspan, p)
    save_step = max(0.02, t_max / 500)
    sol = solve(prob, Tsit5(), reltol=1e-6, abstol=1e-8, maxiters=50000, saveat=save_step)
    
    t = sol.t
    x = [u[1] for u in sol.u]
    v = [u[2] for u in sol.u]
    
    # Energy
    E_kin = 0.5 * m * v.^2
    E_pot = 0.5 * k * x.^2
    E_total = E_kin + E_pot
    
    # Natural frequency and damping ratio
    w0 = sqrt(k / m)
    zeta = b / (2 * sqrt(m * k))
    
    plot_data = Dict(
        "displacement" => Dict(
            "x" => t, "y" => x,
            "type" => "scatter", "mode" => "lines",
            "name" => "Displacement (m)", "line" => Dict("color" => "#00f5ff", "width" => 3)
        ),
        "velocity" => Dict(
            "x" => t, "y" => v,
            "type" => "scatter", "mode" => "lines",
            "name" => "Velocity (m/s)", "line" => Dict("color" => "#ff2a6d", "width" => 3)
        ),
        "energy" => Dict(
            "x" => t, "y" => E_total,
            "type" => "scatter", "mode" => "lines",
            "name" => "Total Energy (J)", "line" => Dict("color" => "#05ffa1", "width" => 3)
        ),
        "phase_space" => Dict(
            "x" => x, "y" => v,
            "type" => "scatter", "mode" => "lines",
            "name" => "Phase Space (x vs v)", "line" => Dict("color" => "#a855f7", "width" => 2)
        )
    )
    
    metadata = Dict(
        "natural_frequency" => w0 / (2 * pi),
        "period" => T0,
        "damping_ratio" => zeta,
        "drive_frequency" => f_drive,
        "initial_displacement" => x0
    )
    
    states = hcat(x, v, E_kin, E_pot, E_total)
    
    return SimulationResult(
        "Spring-Mass System",
        SPRING_MASS_PARAMS,
        t,
        states,
        metadata,
        plot_data
    )
end

export SPRING_MASS_PARAMS, simulate

end # module
