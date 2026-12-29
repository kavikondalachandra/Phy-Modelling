"""
PhysicsModels.jl - Base physics models and common utilities
"""
module PhysicsModels

using DifferentialEquations, LinearAlgebra, Statistics
using Plots, PlotlyJS, PlotlyBase
using JSON3, YAML

# Abstract base types
abstract type AbstractPhysicsModel end
abstract type AbstractSimulationResult end

# Common parameters structure
struct PhysicsParameters
    name::String
    description::String
    parameters::Dict{String, Any}
    units::Dict{String, String}
    defaults::Dict{String, Any}
    ranges::Dict{String, Tuple}
end

# Base simulation result
struct SimulationResult <: AbstractSimulationResult
    model_name::String
    parameters::PhysicsParameters
    time_points::Vector{Float64}
    states::Matrix{Float64}
    metadata::Dict{String, Any}
    plot_data::Dict{String, Any}
end

# Create default parameters - flexible type signatures
function create_parameters(name::String, description::String, 
                          params::Dict{String, <:Any},
                          units::Dict{String, String},
                          defaults::Dict{String, <:Any},
                          ranges::Dict{String, <:Tuple})
    return PhysicsParameters(name, description, params, units, defaults, ranges)
end

# Also accept String values for parameters descriptions
function create_parameters(name::String, description::String, 
                          params::Dict{String, String},
                          units::Dict{String, String},
                          defaults::Dict{String, <:Any},
                          ranges::Dict{String, <:Tuple})
    # Convert String dict to Any dict
    params_any = Dict{String, Any}(k => v for (k, v) in params)
    return PhysicsParameters(name, description, params_any, units, defaults, ranges)
end

# Common utility functions
function validate_parameters(params::PhysicsParameters, values::Dict{String, Any})
    for (key, range_tuple) in params.ranges
        if haskey(values, key)
            val = values[key]
            if length(range_tuple) == 2
                min_val, max_val = range_tuple
                if min_val !== nothing && max_val !== nothing
                    if val < min_val || val > max_val
                        return false, "Parameter \$key = \$val out of range [\$min_val, \$max_val]"
                    end
                end
            end
        end
    end
    return true, "OK"
end

function get_default_values(params::PhysicsParameters)
    return params.defaults
end

function get_parameter_info(params::PhysicsParameters)
    info = []
    for (key, value) in params.parameters
        push!(info, Dict(
            "name" => key,
            "description" => value,
            "unit" => get(params.units, key, ""),
            "default" => get(params.defaults, key, nothing),
            "range" => get(params.ranges, key, (nothing, nothing))
        ))
    end
    return info
end

# Export
export AbstractPhysicsModel, AbstractSimulationResult
export PhysicsParameters, SimulationResult
export create_parameters, validate_parameters, get_default_values, get_parameter_info

end # module
