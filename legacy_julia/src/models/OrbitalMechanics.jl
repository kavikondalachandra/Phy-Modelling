"""
OrbitalMechanics.jl - Two-body orbital mechanics simulation
"""
module OrbitalMechanics

using ..PhysicsModels
using DifferentialEquations, LinearAlgebra, Statistics
using Plots, PlotlyJS, PlotlyBase
using JSON3

const ORBITAL_PARAMS = create_parameters(
    "Orbital Mechanics",
    "Simulates two-body orbital motion (planets, satellites)",
    Dict(
        "central_mass" => "Central body mass (kg)",
        "orbiting_mass" => "Orbiting body mass (kg)",
        "semi_major_axis" => "Semi-major axis (m)",
        "eccentricity" => "Orbit eccentricity (0-1)",
        "inclination" => "Orbit inclination (degrees)",
        "initial_true_anomaly" => "Initial true anomaly (degrees)",
        "G" => "Gravitational constant (m^3/kg/s^2)",
        "t_max" => "Maximum simulation time (s)"
    ),
    Dict(
        "central_mass" => "kg",
        "orbiting_mass" => "kg",
        "semi_major_axis" => "m",
        "eccentricity" => "-",
        "inclination" => "deg",
        "initial_true_anomaly" => "deg",
        "G" => "m^3/kg/s^2",
        "t_max" => "s"
    ),
    Dict(
        "central_mass" => 5.972e24,
        "orbiting_mass" => 1000.0,
        "semi_major_axis" => 6.771e6,
        "eccentricity" => 0.01,
        "inclination" => 0.0,
        "initial_true_anomaly" => 0.0,
        "G" => 6.67430e-11,
        "t_max" => 5400.0
    ),
    Dict(
        "central_mass" => (1e20, 1e30),
        "orbiting_mass" => (1.0, 1e6),
        "semi_major_axis" => (6.371e6, 1e12),
        "eccentricity" => (0.0, 0.99),
        "inclination" => (0.0, 180.0),
        "initial_true_anomaly" => (0.0, 360.0),
        "G" => (6.67e-11, 6.68e-11),
        "t_max" => (100.0, 1e7)
    )
)

function orbital_ode!(du, u, p, t)
    x, y, z, vx, vy, vz = u
    mu = p
    
    r = sqrt(x^2 + y^2 + z^2)
    r3 = r^3
    
    ax = -mu * x / r3
    ay = -mu * y / r3
    az = -mu * z / r3
    
    du[1] = vx
    du[2] = vy
    du[3] = vz
    du[4] = ax
    du[5] = ay
    du[6] = az
end

function simulate(params::Dict{String, Any})
    M = params["central_mass"]
    m = params["orbiting_mass"]
    a = params["semi_major_axis"]
    e = params["eccentricity"]
    i = deg2rad(params["inclination"])
    nu0 = deg2rad(params["initial_true_anomaly"])
    G = params["G"]
    t_max = params["t_max"]
    
    mu = G * (M + m)
    
    # Initial position and velocity from orbital elements
    # Perifocal frame
    r_p = a * (1 - e^2) / (1 + e * cos(nu0))
    r_vec_peri = [r_p * cos(nu0), r_p * sin(nu0), 0.0]
    
    h = sqrt(mu * a * (1 - e^2))
    v_p = h / r_p
    v_vec_peri = [-v_p * sin(nu0), v_p * (e + cos(nu0)), 0.0]
    
    # Rotation to inertial frame (simplified - no RAAN, arg of periapsis)
    # Just inclination rotation
    R = [1 0 0; 0 cos(i) -sin(i); 0 sin(i) cos(i)]
    r_vec = R * r_vec_peri
    v_vec = R * v_vec_peri
    
    u0 = vcat(r_vec, v_vec)
    p = mu
    
    prob = ODEProblem(orbital_ode!, u0, (0.0, t_max), p)
    sol = solve(prob, Tsit5(), reltol=1e-8, abstol=1e-10, maxiters=50000, saveat=t_max/500)
    
    t = sol.t
    nt = length(t)
    
    x = [u[1] for u in sol.u]
    y = [u[2] for u in sol.u]
    z = [u[3] for u in sol.u]
    vx = [u[4] for u in sol.u]
    vy = [u[5] for u in sol.u]
    vz = [u[6] for u in sol.u]
    
    # Orbital energy and angular momentum
    r = sqrt.(x.^2 .+ y.^2 .+ z.^2)
    v = sqrt.(vx.^2 .+ vy.^2 .+ vz.^2)
    E = 0.5 * v.^2 .- mu ./ r
    h_vec = [cross([x[i], y[i], z[i]], [vx[i], vy[i], vz[i]]) for i in 1:nt]
    h_mag = norm.(h_vec)
    
    # Period
    T = 2 * pi * sqrt(a^3 / mu)
    
    plot_data = Dict(
        "orbit_3d" => Dict(
            "x" => x, "y" => y, "z" => z,
            "type" => "scatter3d", "mode" => "lines",
            "name" => "Keplerian Orbit", "line" => Dict("color" => "#00f5ff", "width" => 5)
        ),
        "central_body" => Dict(
            "x" => [0.0], "y" => [0.0], "z" => [0.0],
            "type" => "scatter3d", "mode" => "markers",
            "name" => "Central Mass (Primary)", "marker" => Dict("size" => 12, "color" => "#fbbf24")
        ),
        "energy" => Dict(
            "x" => t, "y" => E,
            "type" => "scatter", "mode" => "lines",
            "name" => "Specific Energy (J/kg)", "line" => Dict("color" => "#ff2a6d", "width" => 3)
        ),
        "angular_momentum" => Dict(
            "x" => t, "y" => h_mag,
            "type" => "scatter", "mode" => "lines",
            "name" => "Specific Angular Momentum (m²/s)", "line" => Dict("color" => "#05ffa1", "width" => 3)
        )
    )
    
    metadata = Dict(
        "semi_major_axis" => a,
        "eccentricity" => e,
        "period" => T,
        "orbital_energy" => E[1],
        "angular_momentum" => h_mag[1]
    )
    
    states = hcat(x, y, z, vx, vy, vz)
    
    return SimulationResult(
        "Orbital Mechanics",
        ORBITAL_PARAMS,
        t,
        states,
        metadata,
        plot_data
    )
end

export ORBITAL_PARAMS, simulate

end # module
