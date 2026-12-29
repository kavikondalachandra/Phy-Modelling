"""
Pendulum.jl - Simple and compound pendulum simulations
"""
module Pendulum

using ..PhysicsModels
using DifferentialEquations, LinearAlgebra, Statistics
using Plots, PlotlyJS, PlotlyBase
using JSON3

const PENDULUM_PARAMS = create_parameters(
    "Pendulum",
    "Simulates simple and compound pendulum motion",
    Dict(
        "length" => "Length of pendulum (m)",
        "mass" => "Mass of bob (kg)",
        "initial_angle" => "Initial angle from vertical (degrees)",
        "initial_angular_velocity" => "Initial angular velocity (rad/s)",
        "gravity" => "Gravitational acceleration (m/s^2)",
        "damping" => "Damping coefficient (N·m·s/rad)",
        "drive_frequency" => "Drive frequency (Hz)",
        "drive_amplitude" => "Drive amplitude (N·m)"
    ),
    Dict(
        "length" => "m",
        "mass" => "kg",
        "initial_angle" => "deg",
        "initial_angular_velocity" => "rad/s",
        "gravity" => "m/s^2",
        "damping" => "N·m·s/rad",
        "drive_frequency" => "Hz",
        "drive_amplitude" => "N·m"
    ),
    Dict(
        "length" => 1.0,
        "mass" => 1.0,
        "initial_angle" => 30.0,
        "initial_angular_velocity" => 0.0,
        "gravity" => 9.81,
        "damping" => 0.0,
        "drive_frequency" => 0.0,
        "drive_amplitude" => 0.0
    ),
    Dict(
        "length" => (0.1, 10.0),
        "mass" => (0.01, 100.0),
        "initial_angle" => (-180.0, 180.0),
        "initial_angular_velocity" => (-50.0, 50.0),
        "gravity" => (1.0, 20.0),
        "damping" => (0.0, 10.0),
        "drive_frequency" => (0.0, 10.0),
        "drive_amplitude" => (0.0, 100.0)
    )
)

function pendulum_ode!(du, u, p, t)
    theta, omega = u
    L, m, g, b, w_drive, A_drive = p
    
    # Driving torque
    tau_drive = A_drive * sin(w_drive * t)
    
    # Equation: theta_ddot + (b/m*L^2)*theta_dot + (g/L)*sin(theta) = tau_drive/(m*L^2)
    theta_ddot = - (b / (m * L^2)) * omega - (g / L) * sin(theta) + tau_drive / (m * L^2)
    
    du[1] = omega
    du[2] = theta_ddot
end

function simulate(params::Dict{String, Any})
    L = params["length"]
    m = params["mass"]
    theta0 = deg2rad(params["initial_angle"])
    omega0 = params["initial_angular_velocity"]
    g = params["gravity"]
    b = params["damping"]
    f_drive = params["drive_frequency"]
    A_drive = params["drive_amplitude"]
    w_drive = 2 * pi * f_drive
    
    u0 = [theta0, omega0]
    p = (L, m, g, b, w_drive, A_drive)
    
    # Simulate for 20 seconds or 20 periods, whichever is longer
    T0 = 2 * pi * sqrt(L / g)
    t_max = max(20.0, 20 * T0)
    tspan = (0.0, t_max)
    
    prob = ODEProblem(pendulum_ode!, u0, tspan, p)
    save_step = max(0.02, t_max / 500)
    sol = solve(prob, Tsit5(), reltol=1e-6, abstol=1e-8, maxiters=50000, saveat=save_step)
    
    t = sol.t
    theta = [u[1] for u in sol.u]
    omega = [u[2] for u in sol.u]
    
    # Energy
    E_kin = 0.5 * m * L^2 * omega.^2
    E_pot = m * g * L * (1 .- cos.(theta))
    E_total = E_kin + E_pot
    
    # Period detection (zero crossings of omega)
    period = 2 * pi * sqrt(L / g)  # Small angle approximation
    
    plot_data = Dict(
        "angle" => Dict(
            "x" => t, "y" => rad2deg.(theta),
            "type" => "scatter", "mode" => "lines",
            "name" => "Angle (deg)", "line" => Dict("color" => "#00f5ff", "width" => 3)
        ),
        "angular_velocity" => Dict(
            "x" => t, "y" => omega,
            "type" => "scatter", "mode" => "lines",
            "name" => "Angular Velocity (rad/s)", "line" => Dict("color" => "#ff2a6d", "width" => 3)
        ),
        "energy" => Dict(
            "x" => t, "y" => E_total,
            "type" => "scatter", "mode" => "lines",
            "name" => "Total Energy (J)", "line" => Dict("color" => "#05ffa1", "width" => 3)
        ),
        "phase_space" => Dict(
            "x" => rad2deg.(theta), "y" => omega,
            "type" => "scatter", "mode" => "lines",
            "name" => "Phase Space (θ vs ω)", "line" => Dict("color" => "#a855f7", "width" => 2)
        )
    )
    
    metadata = Dict(
        "period" => period,
        "initial_angle" => params["initial_angle"],
        "max_angle" => maximum(abs.(rad2deg.(theta))),
        "damping" => b,
        "drive_frequency" => f_drive
    )
    
    states = hcat(theta, omega, E_kin, E_pot, E_total)
    
    return SimulationResult(
        "Pendulum",
        PENDULUM_PARAMS,
        t,
        states,
        metadata,
        plot_data
    )
end

export PENDULUM_PARAMS, simulate

end # module
