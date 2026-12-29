"""
ElectricField.jl - Electric field and potential simulation
"""
module ElectricField

using ..PhysicsModels
using DifferentialEquations, LinearAlgebra, Statistics
using Plots, PlotlyJS, PlotlyBase
using JSON3

const EFIELD_PARAMS = create_parameters(
    "Electric Field",
    "Simulates electric fields and particle motion in electric fields",
    Dict(
        "charge_config" => "Charge configuration",
        "particle_charge" => "Test particle charge (C)",
        "particle_mass" => "Test particle mass (kg)",
        "initial_position" => "Initial position [x, y, z] (m)",
        "initial_velocity" => "Initial velocity [vx, vy, vz] (m/s)",
        "t_max" => "Maximum simulation time (s)"
    ),
    Dict(
        "charge_config" => "-",
        "particle_charge" => "C",
        "particle_mass" => "kg",
        "initial_position" => "m",
        "initial_velocity" => "m/s",
        "t_max" => "s"
    ),
    Dict(
        "charge_config" => "dipole",
        "particle_charge" => 1.602e-19,
        "particle_mass" => 9.109e-31,
        "initial_position" => [0.1, 0.0, 0.0],
        "initial_velocity" => [0.0, 1e6, 0.0],
        "t_max" => 1e-8
    ),
    Dict(
        "charge_config" => (nothing, nothing),
        "particle_charge" => (-1e-18, 1e-18),
        "particle_mass" => (1e-31, 1e-25),
        "initial_position" => (-1.0, 1.0),
        "initial_velocity" => (-1e7, 1e7),
        "t_max" => (1e-10, 1e-6)
    )
)

# Build parallel plates charges
parallel_plates_charges = vcat(
    [Dict("q" => 1.602e-18, "pos" => [-0.1, y, 0.0]) for y in -0.1:0.02:0.1],
    [Dict("q" => -1.602e-18, "pos" => [0.1, y, 0.0]) for y in -0.1:0.02:0.1]
)

const CHARGE_CONFIGS = Dict(
    "dipole" => [
        Dict("q" => 1.602e-19, "pos" => [0.05, 0.0, 0.0]),
        Dict("q" => -1.602e-19, "pos" => [-0.05, 0.0, 0.0])
    ],
    "single_positive" => [
        Dict("q" => 1.602e-19, "pos" => [0.0, 0.0, 0.0])
    ],
    "single_negative" => [
        Dict("q" => -1.602e-19, "pos" => [0.0, 0.0, 0.0])
    ],
    "quadrupole" => [
        Dict("q" => 1.602e-19, "pos" => [0.05, 0.0, 0.0]),
        Dict("q" => -1.602e-19, "pos" => [-0.05, 0.0, 0.0]),
        Dict("q" => -1.602e-19, "pos" => [0.0, 0.05, 0.0]),
        Dict("q" => 1.602e-19, "pos" => [0.0, -0.05, 0.0])
    ],
    "parallel_plates" => parallel_plates_charges
)

const K_E = 8.9875517923e9  # Coulomb constant

function electric_field(pos, charges)
    E = [0.0, 0.0, 0.0]
    for ch in charges
        r_vec = pos .- ch["pos"]
        # Softened Coulomb distance to prevent singularity when r -> 0
        r_soft = sqrt(dot(r_vec, r_vec) + 1e-5)
        E .+= K_E * ch["q"] * r_vec / (r_soft^3)
    end
    return E
end

function electric_potential(pos, charges)
    V = 0.0
    for ch in charges
        r_soft = sqrt(dot(pos .- ch["pos"], pos .- ch["pos"]) + 1e-5)
        V += K_E * ch["q"] / r_soft
    end
    return V
end

function efield_ode!(du, u, p, t)
    x, y, z, vx, vy, vz = u
    q, m, charges = p
    
    pos = [x, y, z]
    E = electric_field(pos, charges)
    
    ax = q * E[1] / m
    ay = q * E[2] / m
    az = q * E[3] / m
    
    du[1] = vx
    du[2] = vy
    du[3] = vz
    du[4] = ax
    du[5] = ay
    du[6] = az
end

function simulate(params::Dict{String, Any})
    config_name = string(params["charge_config"])
    q = Float64(params["particle_charge"])
    m = Float64(params["particle_mass"])
    raw_pos0 = params["initial_position"]
    raw_vel0 = params["initial_velocity"]
    t_max = Float64(params["t_max"])
    
    # Safe vector parsing
    pos0 = if isa(raw_pos0, AbstractVector)
        Float64.(raw_pos0)
    elseif isa(raw_pos0, AbstractString)
        nums = [tryparse(Float64, strip(p)) for p in split(replace(raw_pos0, r"[\[\]\(\)]" => ""), r"[,;\s]+")]
        filter!(x -> x !== nothing, nums)
        length(nums) == 3 ? Float64.(nums) : [0.1, 0.0, 0.0]
    else
        [0.1, 0.0, 0.0]
    end

    vel0 = if isa(raw_vel0, AbstractVector)
        Float64.(raw_vel0)
    elseif isa(raw_vel0, AbstractString)
        nums = [tryparse(Float64, strip(p)) for p in split(replace(raw_vel0, r"[\[\]\(\)]" => ""), r"[,;\s]+")]
        filter!(x -> x !== nothing, nums)
        length(nums) == 3 ? Float64.(nums) : [0.0, 1e6, 0.0]
    else
        [0.0, 1e6, 0.0]
    end

    charges = haskey(CHARGE_CONFIGS, config_name) ? CHARGE_CONFIGS[config_name] : CHARGE_CONFIGS["dipole"]
    
    u0 = vcat(pos0, vel0)
    p = (q, m, charges)
    
    prob = ODEProblem(efield_ode!, u0, (0.0, t_max), p)
    sol = solve(prob, Tsit5(), reltol=1e-6, abstol=1e-8, maxiters=50000, saveat=t_max/200)
    
    t = sol.t
    x = [u[1] for u in sol.u]
    y = [u[2] for u in sol.u]
    z = [u[3] for u in sol.u]
    vx = [u[4] for u in sol.u]
    vy = [u[5] for u in sol.u]
    vz = [u[6] for u in sol.u]
    
    # Calculate field and potential along trajectory
    E_mag = zeros(length(t))
    V = zeros(length(t))
    for i in 1:length(t)
        pos = [x[i], y[i], z[i]]
        E = electric_field(pos, charges)
        E_mag[i] = norm(E)
        V[i] = electric_potential(pos, charges)
    end
    
    # Create field visualization grid
    xs = range(-0.2, 0.2, length=12)
    ys = range(-0.2, 0.2, length=12)
    grid_x = Float64[]
    grid_y = Float64[]
    grid_z = Float64[]
    grid_u = Float64[]
    grid_v = Float64[]
    grid_w = Float64[]
    for xi in xs
        for yj in ys
            E = electric_field([xi, yj, 0.0], charges)
            push!(grid_x, xi)
            push!(grid_y, yj)
            push!(grid_z, 0.0)
            push!(grid_u, E[1])
            push!(grid_v, E[2])
            push!(grid_w, 0.0)
        end
    end
    
    plot_data = Dict(
        "trajectory_3d" => Dict(
            "x" => x, "y" => y, "z" => z,
            "type" => "scatter3d", "mode" => "lines",
            "name" => "Particle Trajectory", "line" => Dict("color" => "#00f5ff", "width" => 5)
        ),
        "charges" => Dict(
            "x" => [ch["pos"][1] for ch in charges],
            "y" => [ch["pos"][2] for ch in charges],
            "z" => [ch["pos"][3] for ch in charges],
            "type" => "scatter3d", "mode" => "markers",
            "name" => "Source Charges",
            "marker" => Dict(
                "size" => 10,
                "color" => [ch["q"] > 0 ? "#ff2a6d" : "#00f5ff" for ch in charges]
            )
        ),
        "electric_field" => Dict(
            "x" => grid_x, "y" => grid_y, "z" => grid_z,
            "u" => grid_u, "v" => grid_v, "w" => grid_w,
            "type" => "cone",
            "name" => "E Field Vector",
            "sizemode" => "scaled",
            "sizeref" => 1.5,
            "colorscale" => "Turbo"
        ),
        "potential" => Dict(
            "x" => t, "y" => V,
            "type" => "scatter", "mode" => "lines",
            "name" => "Potential (V)", "line" => Dict("color" => "#05ffa1", "width" => 3)
        ),
        "kinetic_energy" => Dict(
            "x" => t,
            "y" => 0.5 * m * (vx.^2 .+ vy.^2 .+ vz.^2),
            "type" => "scatter", "mode" => "lines",
            "name" => "Kinetic Energy (J)", "line" => Dict("color" => "#ffb800", "width" => 3)
        )
    )
    
    metadata = Dict(
        "charge_config" => config_name,
        "particle_charge" => q,
        "particle_mass" => m,
        "final_energy" => 0.5 * m * (vx[end]^2 + vy[end]^2 + vz[end]^2)
    )
    
    states = hcat(x, y, z, vx, vy, vz)
    
    return SimulationResult(
        "Electric Field",
        EFIELD_PARAMS,
        t,
        states,
        metadata,
        plot_data
    )
end

export EFIELD_PARAMS, simulate

end # module
