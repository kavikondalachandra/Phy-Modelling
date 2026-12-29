"""
QuantumMechanics.jl - Basic quantum mechanics simulations
"""
module QuantumMechanics

using ..PhysicsModels
using DifferentialEquations, LinearAlgebra, Statistics
using Plots, PlotlyJS, PlotlyBase
using JSON3

const QUANTUM_PARAMS = create_parameters(
    "Quantum Mechanics",
    "Simulates quantum mechanical systems",
    Dict(
        "system" => "Quantum system type",
        "mass" => "Particle mass (kg)",
        "hbar" => "Reduced Planck constant (J*s)",
        "potential" => "Potential function",
        "nx" => "Spatial grid points",
        "x_min" => "Minimum x (m)",
        "x_max" => "Maximum x (m)",
        "t_max" => "Maximum time (s)"
    ),
    Dict(
        "system" => "-",
        "mass" => "kg",
        "hbar" => "J*s",
        "potential" => "-",
        "nx" => "-",
        "x_min" => "m",
        "x_max" => "m",
        "t_max" => "s"
    ),
    Dict(
        "system" => "particle_in_box",
        "mass" => 9.109e-31,
        "hbar" => 1.054571817e-34,
        "potential" => "infinite_well",
        "nx" => 200,
        "x_min" => 0.0,
        "x_max" => 1e-9,
        "t_max" => 1e-15
    ),
    Dict(
        "system" => (nothing, nothing),
        "mass" => (1e-31, 1e-25),
        "hbar" => (1.05e-34, 1.06e-34),
        "potential" => (nothing, nothing),
        "nx" => (50, 500),
        "x_min" => (-1e-8, 0.0),
        "x_max" => (0.0, 1e-8),
        "t_max" => (1e-16, 1e-12)
    )
)

function simulate(params::Dict{String, Any})
    system = params["system"]
    m = params["mass"]
    hbar = params["hbar"]
    nx = Int(params["nx"])
    x_min = params["x_min"]
    x_max = params["x_max"]
    t_max = params["t_max"]
    
    dx = (x_max - x_min) / (nx - 1)
    x = range(x_min, x_max, length=nx)
    
    # Potential
    V = zeros(nx)
    if params["potential"] == "infinite_well"
        V[1] = 1e20
        V[end] = 1e20
    elseif params["potential"] == "harmonic"
        V .= 0.5 * m * (1e15)^2 * (x .- (x_max+x_min)/2).^2
    elseif params["potential"] == "free"
        V .= 0.0
    end
    
    # Hamiltonian matrix (finite difference)
    H = zeros(nx, nx)
    for i in 1:nx
        H[i,i] = hbar^2 / (m * dx^2) + V[i]
        if i > 1
            H[i,i-1] = -hbar^2 / (2 * m * dx^2)
        end
        if i < nx
            H[i,i+1] = -hbar^2 / (2 * m * dx^2)
        end
    end
    
    # Eigenvalues and eigenvectors
    eigvals, eigvecs = eigen(H)
    
    # Ground state
    psi0 = eigvecs[:, 1]
    psi0 = psi0 / sqrt(sum(abs2.(psi0)) * dx)
    
    # Time evolution
    nt = 100
    t = range(0, t_max, length=nt)
    psi_t = zeros(ComplexF64, nx, nt)
    
    # Coefficients in energy eigenbasis
    c = eigvecs \ psi0
    for i in 1:nt
        psi_t[:, i] = eigvecs * (exp.(-1im * eigvals .* t[i] ./ hbar) .* c)
    end
    
    prob_density = abs2.(psi_t)
    
    plot_data = Dict(
        "probability_density" => Dict(
            "x" => x, "y" => prob_density[:, 1],
            "type" => "scatter", "mode" => "lines",
            "name" => "|ψ|² at t=0", "line" => Dict("color" => "blue", "width" => 2)
        ),
        "wavefunction_real" => Dict(
            "x" => x, "y" => real.(psi_t[:, 1]),
            "type" => "scatter", "mode" => "lines",
            "name" => "Re(ψ)", "line" => Dict("color" => "red", "width" => 2)
        ),
        "wavefunction_imag" => Dict(
            "x" => x, "y" => imag.(psi_t[:, 1]),
            "type" => "scatter", "mode" => "lines",
            "name" => "Im(ψ)", "line" => Dict("color" => "green", "width" => 2)
        ),
        "energy_levels" => Dict(
            "x" => collect(1:min(20, length(eigvals))), "y" => eigvals[1:min(20, length(eigvals))],
            "type" => "bar", "name" => "Energy Levels (First 20)"
        )
    )
    
    metadata = Dict(
        "system" => system,
        "ground_state_energy" => eigvals[1],
        "first_excited_energy" => eigvals[2],
        "mass" => m
    )
    
    states = hcat(real(psi_t), imag(psi_t), prob_density)
    
    return SimulationResult(
        "Quantum Mechanics",
        QUANTUM_PARAMS,
        collect(t),
        states,
        metadata,
        plot_data
    )
end

export QUANTUM_PARAMS, simulate

end # module
