"""
ProjectileMotion.jl - Projectile motion simulation with air resistance
"""
module ProjectileMotion

using ..PhysicsModels
using DifferentialEquations, LinearAlgebra, Statistics
using Plots, PlotlyJS, PlotlyBase
using JSON3

# Projectile parameters
const PROJECTILE_PARAMS = create_parameters(
    "Projectile Motion",
    "Simulates projectile motion with optional air resistance",
    Dict(
        "initial_velocity" => "Initial velocity magnitude (m/s)",
        "launch_angle" => "Launch angle from horizontal (degrees)",
        "initial_height" => "Initial height above ground (m)",
        "mass" => "Mass of projectile (kg)",
        "drag_coefficient" => "Drag coefficient (dimensionless)",
        "cross_sectional_area" => "Cross-sectional area (m^2)",
        "air_density" => "Air density (kg/m^3)",
        "gravity" => "Gravitational acceleration (m/s^2)"
    ),
    Dict(
        "initial_velocity" => "m/s",
        "launch_angle" => "deg",
        "initial_height" => "m",
        "mass" => "kg",
        "drag_coefficient" => "-",
        "cross_sectional_area" => "m^2",
        "air_density" => "kg/m^3",
        "gravity" => "m/s^2"
    ),
    Dict(
        "initial_velocity" => 20.0,
        "launch_angle" => 45.0,
        "initial_height" => 0.0,
        "mass" => 0.1,
        "drag_coefficient" => 0.47,
        "cross_sectional_area" => 0.001,
        "air_density" => 1.225,
        "gravity" => 9.81
    ),
    Dict(
        "initial_velocity" => (0.1, 100.0),
        "launch_angle" => (0.0, 90.0),
        "initial_height" => (0.0, 100.0),
        "mass" => (0.001, 10.0),
        "drag_coefficient" => (0.0, 2.0),
        "cross_sectional_area" => (0.0001, 1.0),
        "air_density" => (0.1, 5.0),
        "gravity" => (1.0, 20.0)
    )
)

# ODE function for projectile motion
function projectile_ode!(du, u, p, t)
    x, y, vx, vy = u
    mass, Cd, A, rho, g = p
    
    v = sqrt(vx^2 + vy^2)
    
    if v > 0
        Fd = 0.5 * Cd * A * rho * v^2
        ax_drag = -Fd * vx / (mass * v)
        ay_drag = -Fd * vy / (mass * v)
    else
        ax_drag = 0.0
        ay_drag = 0.0
    end
    
    ax = ax_drag
    ay = ay_drag - g
    
    du[1] = vx
    du[2] = vy
    du[3] = ax
    du[4] = ay
end

function ground_condition(u, t, integrator)
    return u[2]
end

function simulate(params::Dict{String, Any})
    v0 = params["initial_velocity"]
    theta = deg2rad(params["launch_angle"])
    y0 = params["initial_height"]
    mass = params["mass"]
    Cd = params["drag_coefficient"]
    A = params["cross_sectional_area"]
    rho = params["air_density"]
    g = params["gravity"]
    
    u0 = [0.0, y0, v0 * cos(theta), v0 * sin(theta)]
    p = (mass, Cd, A, rho, g)
    
    t_max = 2 * v0 * sin(theta) / g + 10.0
    tspan = (0.0, t_max)
    
    prob = ODEProblem(projectile_ode!, u0, tspan, p)
    
    cb = ContinuousCallback(ground_condition, terminate!, 
                           save_positions=(false, true))
    
    sol = solve(prob, Tsit5(), callback=cb, 
                reltol=1e-6, abstol=1e-9,
                saveat=0.01)
    
    t = sol.t
    x = [u[1] for u in sol.u]
    y = [u[2] for u in sol.u]
    vx = [u[3] for u in sol.u]
    vy = [u[4] for u in sol.u]
    v = sqrt.(vx.^2 .+ vy.^2)
    
    range = x[end]
    max_height = maximum(y)
    flight_time = t[end]
    impact_velocity = v[end]
    
    plot_data = Dict(
        "trajectory" => Dict(
            "x" => x, "y" => y,
            "type" => "scatter", "mode" => "lines",
            "name" => "Trajectory", "line" => Dict("color" => "blue", "width" => 2)
        ),
        "velocity" => Dict(
            "x" => t, "y" => v,
            "type" => "scatter", "mode" => "lines",
            "name" => "Speed", "line" => Dict("color" => "red", "width" => 2)
        ),
        "height" => Dict(
            "x" => t, "y" => y,
            "type" => "scatter", "mode" => "lines",
            "name" => "Height", "line" => Dict("color" => "green", "width" => 2)
        )
    )
    
    metadata = Dict(
        "range" => range,
        "max_height" => max_height,
        "flight_time" => flight_time,
        "impact_velocity" => impact_velocity,
        "initial_velocity" => v0,
        "launch_angle" => params["launch_angle"]
    )
    
    states = hcat(x, y, vx, vy, v)
    
    return SimulationResult(
        "Projectile Motion",
        PROJECTILE_PARAMS,
        t,
        states,
        metadata,
        plot_data
    )
end

function simulate_simple(params::Dict{String, Any})
    v0 = params["initial_velocity"]
    theta = deg2rad(params["launch_angle"])
    y0 = params["initial_height"]
    g = params["gravity"]
    
    t_flight = (v0 * sin(theta) + sqrt((v0 * sin(theta))^2 + 2 * g * y0)) / g
    t = range(0, t_flight, length=200)
    
    x = v0 * cos(theta) * t
    y = y0 + v0 * sin(theta) * t - 0.5 * g * t.^2
    vx = fill(v0 * cos(theta), length(t))
    vy = v0 * sin(theta) .- g * t
    v = sqrt.(vx.^2 .+ vy.^2)
    
    range = x[end]
    max_height = maximum(y)
    flight_time = t_flight
    impact_velocity = v[end]
    
    plot_data = Dict(
        "trajectory" => Dict(
            "x" => collect(x), "y" => collect(y),
            "type" => "scatter", "mode" => "lines",
            "name" => "Trajectory", "line" => Dict("color" => "blue", "width" => 2)
        ),
        "velocity" => Dict(
            "x" => collect(t), "y" => collect(v),
            "type" => "scatter", "mode" => "lines",
            "name" => "Speed", "line" => Dict("color" => "red", "width" => 2)
        )
    )
    
    metadata = Dict(
        "range" => range,
        "max_height" => max_height,
        "flight_time" => flight_time,
        "impact_velocity" => impact_velocity
    )
    
    states = hcat(collect(x), collect(y), collect(vx), collect(vy), collect(v))
    
    return SimulationResult(
        "Projectile Motion (No Drag)",
        PROJECTILE_PARAMS,
        collect(t),
        states,
        metadata,
        plot_data
    )
end

export PROJECTILE_PARAMS, simulate, simulate_simple

end # module
