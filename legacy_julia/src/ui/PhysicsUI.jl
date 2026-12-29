"""
PhysicsUI.jl - Main UI logic and model orchestration
"""
module PhysicsUI

using Stipple, StipplePlotly
using GenieFramework
using JSON3
using Printf

# Import models
using ..ProjectileMotion
using ..Pendulum
using ..SpringMass
using ..WaveEquation
using ..HeatEquation
using ..OrbitalMechanics
using ..ElectricField
using ..FluidDynamics
using ..QuantumMechanics
using ..Thermodynamics
using ..PhysicsModels

# Available models
const MODELS = Dict(
    "Projectile Motion" => Dict(
        "module" => ProjectileMotion,
        "params" => ProjectileMotion.PROJECTILE_PARAMS,
        "simulate" => ProjectileMotion.simulate,
        "icon" => "sports_baseball",
        "category" => "Mechanics"
    ),
    "Pendulum" => Dict(
        "module" => Pendulum,
        "params" => Pendulum.PENDULUM_PARAMS,
        "simulate" => Pendulum.simulate,
        "icon" => "straighten",
        "category" => "Mechanics"
    ),
    "Spring-Mass System" => Dict(
        "module" => SpringMass,
        "params" => SpringMass.SPRING_MASS_PARAMS,
        "simulate" => SpringMass.simulate,
        "icon" => "compress",
        "category" => "Mechanics"
    ),
    "Wave Equation" => Dict(
        "module" => WaveEquation,
        "params" => WaveEquation.WAVE_PARAMS,
        "simulate" => WaveEquation.simulate,
        "icon" => "waves",
        "category" => "Waves"
    ),
    "Heat Equation" => Dict(
        "module" => HeatEquation,
        "params" => HeatEquation.HEAT_PARAMS,
        "simulate" => HeatEquation.simulate,
        "icon" => "local_fire_department",
        "category" => "Thermodynamics"
    ),
    "Orbital Mechanics" => Dict(
        "module" => OrbitalMechanics,
        "params" => OrbitalMechanics.ORBITAL_PARAMS,
        "simulate" => OrbitalMechanics.simulate,
        "icon" => "public",
        "category" => "Astrophysics"
    ),
    "Electric Field" => Dict(
        "module" => ElectricField,
        "params" => ElectricField.EFIELD_PARAMS,
        "simulate" => ElectricField.simulate,
        "icon" => "flash_on",
        "category" => "Electromagnetism"
    ),
    "Fluid Dynamics" => Dict(
        "module" => FluidDynamics,
        "params" => FluidDynamics.FLUID_PARAMS,
        "simulate" => FluidDynamics.simulate,
        "icon" => "water_drop",
        "category" => "Fluid Dynamics"
    ),
    "Quantum Mechanics" => Dict(
        "module" => QuantumMechanics,
        "params" => QuantumMechanics.QUANTUM_PARAMS,
        "simulate" => QuantumMechanics.simulate,
        "icon" => "science",
        "category" => "Quantum"
    ),
    "Thermodynamics" => Dict(
        "module" => Thermodynamics,
        "params" => Thermodynamics.THERMO_PARAMS,
        "simulate" => Thermodynamics.simulate,
        "icon" => "thermostat",
        "category" => "Thermodynamics"
    )
)

const CATEGORIES = ["Mechanics", "Waves", "Thermodynamics", "Astrophysics", "Electromagnetism", "Fluid Dynamics", "Quantum"]

function get_model_info(model_name::String)
    return get(MODELS, model_name, nothing)
end

function get_models_for_category(category::String)
    if category == "All Models" || category == "All" || category == "All Categories"
        return sort(collect(keys(MODELS)))
    end
    models = String[]
    for (name, info) in MODELS
        if info["category"] == category
            push!(models, name)
        end
    end
    sort!(models)
    return models
end

# Get parameter items for reactive UI
function get_parameter_items(model_name::String)
    info = get_model_info(model_name)
    info === nothing && return Vector{Dict{String, Any}}()
    
    params = info["params"]
    items = Vector{Dict{String, Any}}()
    
    # Pre-defined options for select-type parameters
    select_options = Dict(
        "initial_displacement" => ["sin(pi*x)", "gaussian", "triangle"],
        "initial_velocity" => ["0", "gaussian"],
        "boundary_condition" => ["fixed"],
        "initial_temperature" => ["sin(pi*x)", "gaussian", "step", "uniform"],
        "process" => ["isothermal", "adiabatic", "isobaric", "isochoric"],
        "charge_config" => ["dipole", "single_positive", "single_negative", "quadrupole", "parallel_plates"],
        "simulation_type" => ["lid_driven_cavity"],
        "system" => ["particle_in_box"],
        "potential" => ["infinite_well", "harmonic", "free"]
    )
    
    for (key, desc) in params.parameters
        unit = get(params.units, key, "")
        val = get(params.defaults, key, nothing)
        rng = get(params.ranges, key, (nothing, nothing))
        min_v = rng[1]
        max_v = rng[2]
        
        # Only string-default parameters can be select dropdowns
        is_select = isa(val, AbstractString) && haskey(select_options, key)
        opts = is_select ? select_options[key] : String[]
        
        is_num = !is_select && (min_v !== nothing && max_v !== nothing && isa(val, Real))
        is_int = isa(val, Integer)
        
        step_v = 1.0
        if is_int
            step_v = 1.0
        elseif is_num
            span = max_v - min_v
            step_v = span > 10 ? round(span / 100.0, digits=2) : round(span / 100.0, digits=4)
            step_v = max(step_v, 1e-6)
        end
        
        push!(items, Dict{String, Any}(
            "name" => key,
            "description" => desc,
            "unit" => unit,
            "value" => val,
            "min" => min_v,
            "max" => max_v,
            "step" => step_v,
            "is_num" => is_num,
            "is_int" => is_int,
            "is_select" => is_select,
            "options" => opts
        ))
    end
    
    return items
end

# Available plot types for each model
const MODEL_PLOT_TYPES = Dict(
    "Projectile Motion" => [
        "Trajectory (X vs Y)",
        "Speed vs Time",
        "Height vs Time",
        "All Profiles"
    ],
    "Pendulum" => [
        "Angle vs Time",
        "Phase Space (Angle vs Velocity)",
        "Energy vs Time",
        "Angular Velocity vs Time"
    ],
    "Spring-Mass System" => [
        "Displacement vs Time",
        "Phase Space (Position vs Velocity)",
        "Energy vs Time",
        "Velocity vs Time"
    ],
    "Wave Equation" => [
        "Waveform Profile (Animated)",
        "Space-Time Heatmap",
        "Initial Shape"
    ],
    "Heat Equation" => [
        "Temperature Profile (Animated)",
        "Space-Time Heatmap",
        "Initial Temperature"
    ],
    "Orbital Mechanics" => [
        "3D Orbit Trajectory",
        "Orbital Energy vs Time",
        "Angular Momentum vs Time"
    ],
    "Electric Field" => [
        "3D Trajectory & Field",
        "Electrostatic Potential vs Time",
        "Kinetic Energy vs Time"
    ],
    "Fluid Dynamics" => [
        "Vorticity Heatmap",
        "Streamfunction Heatmap",
        "Velocity Magnitude",
        "Velocity Vector Field (3D)"
    ],
    "Quantum Mechanics" => [
        "Probability Density |ψ|²",
        "Wavefunction Re(ψ) & Im(ψ)",
        "Energy Levels (First 20)"
    ],
    "Thermodynamics" => [
        "PV Diagram (P vs V)",
        "Temperature vs Volume",
        "Work & Heat vs Volume",
        "Entropy vs Volume"
    ]
)

function get_plot_types_for_model(model_name::String)
    return get(MODEL_PLOT_TYPES, model_name, ["Default"])
end

# Extract traces and layout for a selected plot type
function get_traces_and_layout(model_name::String, result::PhysicsModels.SimulationResult, plot_type::String; dark_mode::Bool = false)
    traces = Vector{Dict{String, Any}}()
    
    # High-contrast vibrant palette & canvas styling - radiant cosmic canvas
    paper_bg   = dark_mode ? "#081022" : "#0d1b36"
    plot_bg    = dark_mode ? "#050b17" : "#081326"
    text_color = "#f8fafc"
    grid_color = "rgba(56, 189, 248, 0.18)"
    zero_color = "rgba(56, 189, 248, 0.40)"
    
    layout = Dict{String, Any}(
        "margin" => Dict("l" => 60, "r" => 40, "t" => 60, "b" => 60),
        "showlegend" => true,
        "paper_bgcolor" => paper_bg,
        "plot_bgcolor" => plot_bg,
        "font" => Dict("color" => text_color, "family" => "Roboto, sans-serif", "size" => 12),
        "legend" => Dict("font" => Dict("color" => text_color), "bgcolor" => "rgba(0,0,0,0)"),
        "xaxis" => Dict("gridcolor" => grid_color, "zerolinecolor" => zero_color, "color" => text_color),
        "yaxis" => Dict("gridcolor" => grid_color, "zerolinecolor" => zero_color, "color" => text_color)
    )
    is_3d = false
    
    # Guard against mismatched simulation result on model switch
    if result.model_name != model_name
        return Dict{String, Any}(
            "traces" => traces,
            "layout" => layout,
            "is_3d" => false
        )
    end
    
    pd = result.plot_data
    
    if model_name == "Projectile Motion"
        if plot_type == "Speed vs Time"
            haskey(pd, "velocity") && push!(traces, pd["velocity"])
            layout["title"] = "Projectile Motion: Speed vs Time"
            layout["xaxis"] = Dict("title" => "Time (s)")
            layout["yaxis"] = Dict("title" => "Speed (m/s)")
        elseif plot_type == "Height vs Time"
            haskey(pd, "height") && push!(traces, pd["height"])
            layout["title"] = "Projectile Motion: Height vs Time"
            layout["xaxis"] = Dict("title" => "Time (s)")
            layout["yaxis"] = Dict("title" => "Height (m)")
        elseif plot_type == "All Profiles"
            for k in ["trajectory", "velocity", "height"]
                haskey(pd, k) && push!(traces, pd[k])
            end
            layout["title"] = "Projectile Motion: All Profiles"
            layout["xaxis"] = Dict("title" => "X / Time")
            layout["yaxis"] = Dict("title" => "Y / Speed")
        else # Default Trajectory
            haskey(pd, "trajectory") && push!(traces, pd["trajectory"])
            layout["title"] = "Projectile Motion: Trajectory (X vs Y)"
            layout["xaxis"] = Dict("title" => "Horizontal Distance (m)")
            layout["yaxis"] = Dict("title" => "Height (m)")
        end
        
    elseif model_name == "Pendulum"
        if plot_type == "Phase Space (Angle vs Velocity)"
            haskey(pd, "phase_space") && push!(traces, pd["phase_space"])
            layout["title"] = "Pendulum: Phase Space (θ vs ω)"
            layout["xaxis"] = Dict("title" => "Angle (deg)")
            layout["yaxis"] = Dict("title" => "Angular Velocity (rad/s)")
        elseif plot_type == "Energy vs Time"
            haskey(pd, "energy") && push!(traces, pd["energy"])
            layout["title"] = "Pendulum: Total Mechanical Energy vs Time"
            layout["xaxis"] = Dict("title" => "Time (s)")
            layout["yaxis"] = Dict("title" => "Energy (J)")
        elseif plot_type == "Angular Velocity vs Time"
            haskey(pd, "angular_velocity") && push!(traces, pd["angular_velocity"])
            layout["title"] = "Pendulum: Angular Velocity vs Time"
            layout["xaxis"] = Dict("title" => "Time (s)")
            layout["yaxis"] = Dict("title" => "Angular Velocity (rad/s)")
        else # Angle vs Time
            haskey(pd, "angle") && push!(traces, pd["angle"])
            layout["title"] = "Pendulum: Angular Displacement vs Time"
            layout["xaxis"] = Dict("title" => "Time (s)")
            layout["yaxis"] = Dict("title" => "Angle (deg)")
        end
        
    elseif model_name == "Spring-Mass System"
        if plot_type == "Phase Space (Position vs Velocity)"
            haskey(pd, "phase_space") && push!(traces, pd["phase_space"])
            layout["title"] = "Spring-Mass: Phase Space (x vs v)"
            layout["xaxis"] = Dict("title" => "Displacement (m)")
            layout["yaxis"] = Dict("title" => "Velocity (m/s)")
        elseif plot_type == "Energy vs Time"
            haskey(pd, "energy") && push!(traces, pd["energy"])
            layout["title"] = "Spring-Mass: Total Mechanical Energy vs Time"
            layout["xaxis"] = Dict("title" => "Time (s)")
            layout["yaxis"] = Dict("title" => "Energy (J)")
        elseif plot_type == "Velocity vs Time"
            haskey(pd, "velocity") && push!(traces, pd["velocity"])
            layout["title"] = "Spring-Mass: Velocity vs Time"
            layout["xaxis"] = Dict("title" => "Time (s)")
            layout["yaxis"] = Dict("title" => "Velocity (m/s)")
        else # Displacement vs Time
            haskey(pd, "displacement") && push!(traces, pd["displacement"])
            layout["title"] = "Spring-Mass: Displacement vs Time"
            layout["xaxis"] = Dict("title" => "Time (s)")
            layout["yaxis"] = Dict("title" => "Displacement (m)")
        end
        
    elseif model_name == "Wave Equation"
        if plot_type == "Space-Time Heatmap"
            haskey(pd, "space_time") && push!(traces, pd["space_time"])
            layout["title"] = "1D Wave: Space-Time Amplitude Heatmap"
            layout["xaxis"] = Dict("title" => "Time (s)")
            layout["yaxis"] = Dict("title" => "Position (m)")
        elseif plot_type == "Initial Shape"
            haskey(pd, "initial_shape") && push!(traces, pd["initial_shape"])
            layout["title"] = "1D Wave: Initial Displacement Profile"
            layout["xaxis"] = Dict("title" => "Position (m)")
            layout["yaxis"] = Dict("title" => "Displacement (m)")
        else # Animated waveform
            if haskey(pd, "animation_frames") && !isempty(pd["animation_frames"])
                push!(traces, first(pd["animation_frames"]))
            elseif haskey(pd, "initial_shape")
                push!(traces, pd["initial_shape"])
            end
            layout["title"] = "1D Wave: Waveform Profile"
            layout["xaxis"] = Dict("title" => "Position (m)")
            layout["yaxis"] = Dict("title" => "Displacement (m)")
        end
        
    elseif model_name == "Heat Equation"
        if plot_type == "Space-Time Heatmap"
            haskey(pd, "space_time") && push!(traces, pd["space_time"])
            layout["title"] = "Heat Equation: Space-Time Temperature Heatmap"
            layout["xaxis"] = Dict("title" => "Time (s)")
            layout["yaxis"] = Dict("title" => "Position (m)")
        elseif plot_type == "Initial Temperature"
            haskey(pd, "initial_temp") && push!(traces, pd["initial_temp"])
            layout["title"] = "Heat Equation: Initial Temperature Profile"
            layout["xaxis"] = Dict("title" => "Position (m)")
            layout["yaxis"] = Dict("title" => "Temperature (°C)")
        else # Animated temperature
            if haskey(pd, "animation_frames") && !isempty(pd["animation_frames"])
                push!(traces, first(pd["animation_frames"]))
            elseif haskey(pd, "initial_temp")
                push!(traces, pd["initial_temp"])
            end
            layout["title"] = "Heat Equation: Temperature Diffusion Profile"
            layout["xaxis"] = Dict("title" => "Position (m)")
            layout["yaxis"] = Dict("title" => "Temperature (°C)")
        end
        
    elseif model_name == "Orbital Mechanics"
        if plot_type == "Orbital Energy vs Time"
            haskey(pd, "energy") && push!(traces, pd["energy"])
            layout["title"] = "Orbital Mechanics: Specific Orbital Energy vs Time"
            layout["xaxis"] = Dict("title" => "Time (s)")
            layout["yaxis"] = Dict("title" => "Energy (J/kg)")
        elseif plot_type == "Angular Momentum vs Time"
            haskey(pd, "angular_momentum") && push!(traces, pd["angular_momentum"])
            layout["title"] = "Orbital Mechanics: Specific Angular Momentum vs Time"
            layout["xaxis"] = Dict("title" => "Time (s)")
            layout["yaxis"] = Dict("title" => "h (m²/s)")
        else # 3D Orbit
            is_3d = true
            haskey(pd, "orbit_3d") && push!(traces, pd["orbit_3d"])
            haskey(pd, "central_body") && push!(traces, pd["central_body"])
            layout["title"] = "Orbital Mechanics: 3D Keplerian Orbit"
            layout["scene"] = Dict(
                "xaxis" => Dict("title" => "X (m)"),
                "yaxis" => Dict("title" => "Y (m)"),
                "zaxis" => Dict("title" => "Z (m)"),
                "aspectmode" => "data"
            )
        end
        
    elseif model_name == "Electric Field"
        if plot_type == "Electrostatic Potential vs Time"
            haskey(pd, "potential") && push!(traces, pd["potential"])
            layout["title"] = "Electric Field: Potential Along Trajectory"
            layout["xaxis"] = Dict("title" => "Time (s)")
            layout["yaxis"] = Dict("title" => "Potential (V)")
        elseif plot_type == "Kinetic Energy vs Time"
            haskey(pd, "kinetic_energy") && push!(traces, pd["kinetic_energy"])
            layout["title"] = "Electric Field: Particle Kinetic Energy vs Time"
            layout["xaxis"] = Dict("title" => "Time (s)")
            layout["yaxis"] = Dict("title" => "Kinetic Energy (J)")
        else # 3D Trajectory & Field
            is_3d = true
            haskey(pd, "trajectory_3d") && push!(traces, pd["trajectory_3d"])
            haskey(pd, "charges") && push!(traces, pd["charges"])
            haskey(pd, "electric_field") && push!(traces, pd["electric_field"])
            layout["title"] = "Electric Field: 3D Particle Trajectory & Vector Field"
            layout["scene"] = Dict(
                "xaxis" => Dict("title" => "X (m)"),
                "yaxis" => Dict("title" => "Y (m)"),
                "zaxis" => Dict("title" => "Z (m)"),
                "aspectmode" => "data"
            )
        end
        
    elseif model_name == "Fluid Dynamics"
        if plot_type == "Streamfunction Heatmap"
            haskey(pd, "streamfunction") && push!(traces, pd["streamfunction"])
            layout["title"] = "Lid-Driven Cavity: Streamfunction"
            layout["xaxis"] = Dict("title" => "X (m)")
            layout["yaxis"] = Dict("title" => "Y (m)")
        elseif plot_type == "Velocity Magnitude"
            haskey(pd, "velocity_magnitude") && push!(traces, pd["velocity_magnitude"])
            layout["title"] = "Lid-Driven Cavity: Velocity Magnitude"
            layout["xaxis"] = Dict("title" => "X (m)")
            layout["yaxis"] = Dict("title" => "Y (m)")
        elseif plot_type == "Velocity Vector Field (3D)"
            is_3d = true
            haskey(pd, "velocity_field") && push!(traces, pd["velocity_field"])
            layout["title"] = "Lid-Driven Cavity: Velocity Vector Field"
            layout["scene"] = Dict(
                "xaxis" => Dict("title" => "X (m)"),
                "yaxis" => Dict("title" => "Y (m)"),
                "zaxis" => Dict("title" => "Z (m)")
            )
        else # Vorticity
            haskey(pd, "vorticity") && push!(traces, pd["vorticity"])
            layout["title"] = "Lid-Driven Cavity: Vorticity Contour"
            layout["xaxis"] = Dict("title" => "X (m)")
            layout["yaxis"] = Dict("title" => "Y (m)")
        end
        
    elseif model_name == "Quantum Mechanics"
        if plot_type == "Wavefunction Re(ψ) & Im(ψ)"
            haskey(pd, "wavefunction_real") && push!(traces, pd["wavefunction_real"])
            haskey(pd, "wavefunction_imag") && push!(traces, pd["wavefunction_imag"])
            layout["title"] = "Quantum Mechanics: Wavefunction Components"
            layout["xaxis"] = Dict("title" => "Position (m)")
            layout["yaxis"] = Dict("title" => "ψ (1/√m)")
        elseif plot_type == "Energy Levels (First 20)"
            haskey(pd, "energy_levels") && push!(traces, pd["energy_levels"])
            layout["title"] = "Quantum Mechanics: Discrete Energy Levels"
            layout["xaxis"] = Dict("title" => "State Index n")
            layout["yaxis"] = Dict("title" => "Energy (J)")
        else # Probability density
            haskey(pd, "probability_density") && push!(traces, pd["probability_density"])
            layout["title"] = "Quantum Mechanics: Probability Density |ψ(x)|²"
            layout["xaxis"] = Dict("title" => "Position (m)")
            layout["yaxis"] = Dict("title" => "Probability Density (1/m)")
        end
        
    elseif model_name == "Thermodynamics"
        if plot_type == "Temperature vs Volume"
            haskey(pd, "temperature") && push!(traces, pd["temperature"])
            layout["title"] = "Thermodynamics: Temperature vs Volume"
            layout["xaxis"] = Dict("title" => "Volume (m³)")
            layout["yaxis"] = Dict("title" => "Temperature (K)")
        elseif plot_type == "Work & Heat vs Volume"
            haskey(pd, "work_heat") && push!(traces, pd["work_heat"])
            layout["title"] = "Thermodynamics: Cumulative Work Done"
            layout["xaxis"] = Dict("title" => "Volume (m³)")
            layout["yaxis"] = Dict("title" => "Work (J)")
        elseif plot_type == "Entropy vs Volume"
            haskey(pd, "entropy") && push!(traces, pd["entropy"])
            layout["title"] = "Thermodynamics: Entropy Change vs Volume"
            layout["xaxis"] = Dict("title" => "Volume (m³)")
            layout["yaxis"] = Dict("title" => "Entropy (J/K)")
        else # PV diagram
            haskey(pd, "pv_diagram") && push!(traces, pd["pv_diagram"])
            layout["title"] = "Thermodynamics: PV Diagram"
            layout["xaxis"] = Dict("title" => "Volume (m³)")
            layout["yaxis"] = Dict("title" => "Pressure (Pa)")
        end
    else
        # Fallback for generic models
        for (k, v) in pd
            if k != "animation_frames" && isa(v, Dict)
                push!(traces, v)
            end
        end
        layout["title"] = "$(model_name) Simulation"
    end
    
    # Ensure axes have high-contrast grid and colors
    if haskey(layout, "xaxis")
        layout["xaxis"]["gridcolor"] = grid_color
        layout["xaxis"]["zerolinecolor"] = zero_color
        layout["xaxis"]["color"] = text_color
    end
    if haskey(layout, "yaxis")
        layout["yaxis"]["gridcolor"] = grid_color
        layout["yaxis"]["zerolinecolor"] = zero_color
        layout["yaxis"]["color"] = text_color
    end
    if is_3d && haskey(layout, "scene")
        for ax in ["xaxis", "yaxis", "zaxis"]
            if haskey(layout["scene"], ax)
                layout["scene"][ax]["gridcolor"] = grid_color
                layout["scene"][ax]["color"] = text_color
            end
        end
    end
    
    # Ensure trace lines are thick and prominently visible with vibrant colors
    vibrant_color_map = Dict(
        "blue" => "#00f5ff",
        "red" => "#ff2a6d",
        "green" => "#05ffa1",
        "orange" => "#ffb800",
        "purple" => "#c084fc",
        "yellow" => "#fbbf24"
    )
    for tr in traces
        if haskey(tr, "line") && isa(tr["line"], Dict)
            cur_color = get(tr["line"], "color", "")
            if dark_mode && haskey(vibrant_color_map, cur_color)
                tr["line"]["color"] = vibrant_color_map[cur_color]
            end
            if !haskey(tr["line"], "width") || tr["line"]["width"] < 3
                tr["line"]["width"] = 3.2
            end
        end
    end
    
    return Dict{String, Any}(
        "traces" => traces,
        "layout" => layout,
        "is_3d" => is_3d
    )
end

# Sanitize and strictly type-coerce all parameters against model defaults
function sanitize_parameters(model_name::String, params_dict::AbstractDict)
    info = get_model_info(model_name)
    info === nothing && return Dict{String, Any}(string(k) => v for (k, v) in params_dict)
    
    clean_params = Dict{String, Any}()
    defaults = info["params"].defaults
    ranges = info["params"].ranges
    
    for (k, default_val) in defaults
        k_str = string(k)
        raw_val = haskey(params_dict, k_str) ? params_dict[k_str] : (haskey(params_dict, k) ? params_dict[k] : default_val)
        
        if isa(default_val, Integer)
            parsed_int = if isa(raw_val, Number)
                round(Int, raw_val)
            elseif isa(raw_val, AbstractString)
                parsed = tryparse(Float64, strip(raw_val))
                parsed !== nothing ? round(Int, parsed) : default_val
            else
                default_val
            end
            rng = get(ranges, k, (nothing, nothing))
            if rng[1] !== nothing && parsed_int < rng[1]
                parsed_int = round(Int, rng[1])
            elseif rng[2] !== nothing && parsed_int > rng[2]
                parsed_int = round(Int, rng[2])
            end
            clean_params[k_str] = parsed_int
        elseif isa(default_val, Real)
            parsed_flt = if isa(raw_val, Number)
                Float64(raw_val)
            elseif isa(raw_val, AbstractString)
                parsed = tryparse(Float64, strip(raw_val))
                parsed !== nothing ? Float64(parsed) : Float64(default_val)
            else
                Float64(default_val)
            end
            rng = get(ranges, k, (nothing, nothing))
            if rng[1] !== nothing && parsed_flt < rng[1]
                parsed_flt = Float64(rng[1])
            elseif rng[2] !== nothing && parsed_flt > rng[2]
                parsed_flt = Float64(rng[2])
            end
            clean_params[k_str] = parsed_flt
        elseif isa(default_val, AbstractVector)
            if isa(raw_val, AbstractVector)
                clean_params[k_str] = Float64.(raw_val)
            elseif isa(raw_val, AbstractString)
                cleaned = replace(raw_val, r"[\[\]\(\)]" => "")
                parts = split(cleaned, r"[,;\s]+")
                parsed_nums = Float64[]
                for p in parts
                    isempty(strip(p)) && continue
                    v = tryparse(Float64, strip(p))
                    v !== nothing && push!(parsed_nums, v)
                end
                clean_params[k_str] = length(parsed_nums) == length(default_val) ? parsed_nums : copy(default_val)
            else
                clean_params[k_str] = copy(default_val)
            end
        elseif isa(default_val, AbstractString)
            clean_params[k_str] = string(raw_val)
        else
            clean_params[k_str] = raw_val
        end
    end
    
    return clean_params
end

# Format float cleanly for results display
function format_value(v::Any)
    if isa(v, AbstractFloat)
        if isnan(v) || isinf(v)
            return string(v)
        elseif abs(v) >= 1e5 || (abs(v) < 1e-3 && abs(v) > 0)
            return @sprintf("%.4e", v)
        else
            return @sprintf("%.4f", v)
        end
    elseif isa(v, Dict)
        pairs_str = join(["$k: $(format_value(val))" for (k, val) in v], ", ")
        return "{$pairs_str}"
    else
        return string(v)
    end
end

# Generate dedicated 3D traces and layout for any physics model
function get_3d_traces_and_layout(model_name::String, result::PhysicsModels.SimulationResult; 
                                  dark_mode::Bool = false, 
                                  preset::String = "isometric", 
                                  colorscale::String = "Viridis")
    traces = Vector{Dict{String, Any}}()
    
    paper_bg   = dark_mode ? "#081022" : "#0d1b36"
    plot_bg    = dark_mode ? "#050b17" : "#081326"
    text_color = "#f8fafc"
    grid_color = "rgba(56, 189, 248, 0.20)"
    zero_color = "rgba(56, 189, 248, 0.45)"
    scene_bg   = dark_mode ? "#050b17" : "#081326"
    
    # 3D Camera Angles
    camera = Dict{String, Any}(
        "center" => Dict("x" => 0, "y" => 0, "z" => 0)
    )
    if preset == "top"
        camera["eye"] = Dict("x" => 0.001, "y" => 0.001, "z" => 2.4)
        camera["up"] = Dict("x" => 0, "y" => 1, "z" => 0)
    elseif preset == "front"
        camera["eye"] = Dict("x" => 0.001, "y" => -2.4, "z" => 0.001)
        camera["up"] = Dict("x" => 0, "y" => 0, "z" => 1)
    elseif preset == "side"
        camera["eye"] = Dict("x" => 2.4, "y" => 0.001, "z" => 0.001)
        camera["up"] = Dict("x" => 0, "y" => 0, "z" => 1)
    else # isometric
        camera["eye"] = Dict("x" => 1.6, "y" => 1.6, "z" => 1.25)
        camera["up"] = Dict("x" => 0, "y" => 0, "z" => 1)
    end
    
    layout = Dict{String, Any}(
        "margin" => Dict("l" => 10, "r" => 10, "t" => 35, "b" => 15),
        "showlegend" => true,
        "paper_bgcolor" => paper_bg,
        "plot_bgcolor" => plot_bg,
        "font" => Dict("color" => text_color, "family" => "Roboto, sans-serif", "size" => 12),
        "legend" => Dict("font" => Dict("color" => text_color), "bgcolor" => "rgba(0,0,0,0)"),
        "scene" => Dict(
            "bgcolor" => scene_bg,
            "camera" => camera,
            "xaxis" => Dict("gridcolor" => grid_color, "zerolinecolor" => zero_color, "color" => text_color, "title" => "X"),
            "yaxis" => Dict("gridcolor" => grid_color, "zerolinecolor" => zero_color, "color" => text_color, "title" => "Y"),
            "zaxis" => Dict("gridcolor" => grid_color, "zerolinecolor" => zero_color, "color" => text_color, "title" => "Z"),
            "aspectmode" => "auto"
        )
    )
    
    # Guard against mismatched simulation result on model switch
    if result.model_name != model_name
        return Dict{String, Any}(
            "traces" => traces,
            "layout" => layout
        )
    end
    
    pd = result.plot_data
    states = result.states
    t = result.time_points
    
    if model_name == "Projectile Motion"
        x = states[:, 1]
        z = states[:, 2] # altitude
        n = length(x)
        y = [0.03 * x[i] * sin(0.04 * x[i]) for i in 1:n]
        
        # 3D Trajectory Line (Electric Cyan)
        push!(traces, Dict{String, Any}(
            "x" => x, "y" => y, "z" => z,
            "type" => "scatter3d", "mode" => "lines",
            "name" => "3D Flight Path",
            "line" => Dict("color" => "#00f5ff", "width" => 6)
        ))
        
        # Ground shadow
        push!(traces, Dict{String, Any}(
            "x" => x, "y" => y, "z" => zeros(n),
            "type" => "scatter3d", "mode" => "lines",
            "name" => "Ground Track",
            "line" => Dict("color" => "#64748b", "width" => 2, "dash" => "dot")
        ))
        
        # Peak Marker (Vivid Amber)
        max_idx = argmax(z)
        push!(traces, Dict{String, Any}(
            "x" => [x[max_idx]], "y" => [y[max_idx]], "z" => [z[max_idx]],
            "type" => "scatter3d", "mode" => "markers+text",
            "name" => "Apex (Max Height)",
            "marker" => Dict("size" => 8, "color" => "#ffb800"),
            "text" => ["Peak: $(round(z[max_idx], digits=1))m"],
            "textposition" => "top center"
        ))
        
        # Impact Marker (Neon Coral)
        push!(traces, Dict{String, Any}(
            "x" => [x[end]], "y" => [y[end]], "z" => [z[end]],
            "type" => "scatter3d", "mode" => "markers",
            "name" => "Impact Point",
            "marker" => Dict("size" => 9, "color" => "#ff2a6d")
        ))
        
        layout["title"] = "Projectile Motion: 3D Flight Path & Ground Track"
        layout["scene"]["xaxis"]["title"] = "Range X (m)"
        layout["scene"]["yaxis"]["title"] = "Cross-Range Y (m)"
        layout["scene"]["zaxis"]["title"] = "Altitude Z (m)"
        
    elseif model_name == "Pendulum"
        theta = states[:, 1]
        omega = states[:, 2]
        L = 1.0
        n = length(theta)
        
        x_bob = L .* sin.(theta)
        y_bob = [0.1 * omega[i] for i in 1:n]
        z_bob = -L .* cos.(theta)
        
        push!(traces, Dict{String, Any}(
            "x" => x_bob, "y" => y_bob, "z" => z_bob,
            "type" => "scatter3d", "mode" => "lines",
            "name" => "3D Phase Trajectory",
            "line" => Dict("color" => "#00f5ff", "width" => 5)
        ))
        
        push!(traces, Dict{String, Any}(
            "x" => [0.0], "y" => [0.0], "z" => [0.0],
            "type" => "scatter3d", "mode" => "markers",
            "name" => "Pivot Anchor",
            "marker" => Dict("size" => 8, "color" => "#ffb800")
        ))
        
        push!(traces, Dict{String, Any}(
            "x" => [0.0, x_bob[1]], "y" => [0.0, y_bob[1]], "z" => [0.0, z_bob[1]],
            "type" => "scatter3d", "mode" => "lines+markers",
            "name" => "Suspension Rod",
            "line" => Dict("color" => "#94a3b8", "width" => 4),
            "marker" => Dict("size" => [4, 10], "color" => ["#ffb800", "#ff2a6d"])
        ))
        
        layout["title"] = "Pendulum: 3D Spatial Arc & Angular Phase Dynamic"
        layout["scene"]["xaxis"]["title"] = "X Arc (m)"
        layout["scene"]["yaxis"]["title"] = "Phase Rate (rad/s)"
        layout["scene"]["zaxis"]["title"] = "Z Depth (m)"
        
    elseif model_name == "Spring-Mass System"
        pos = states[:, 1]
        vel = states[:, 2]
        n = length(pos)
        
        push!(traces, Dict{String, Any}(
            "x" => pos, "y" => vel, "z" => t,
            "type" => "scatter3d", "mode" => "lines",
            "name" => "Phase-Time Worldline",
            "line" => Dict("color" => "#a855f7", "width" => 5)
        ))
        
        coil_len = 80
        theta_s = range(0, 16*pi, length=coil_len)
        r_coil = 0.05
        push!(traces, Dict{String, Any}(
            "x" => [r_coil * cos(th) for th in theta_s],
            "y" => [r_coil * sin(th) for th in theta_s],
            "z" => range(0, maximum(t)*0.5, length=coil_len),
            "type" => "scatter3d", "mode" => "lines",
            "name" => "Helical Spring Coil",
            "line" => Dict("color" => "#00f5ff", "width" => 3)
        ))
        
        layout["title"] = "Spring-Mass: 3D Phase-Space Worldline (x, v, t)"
        layout["scene"]["xaxis"]["title"] = "Displacement x (m)"
        layout["scene"]["yaxis"]["title"] = "Velocity v (m/s)"
        layout["scene"]["zaxis"]["title"] = "Time t (s)"
        
    elseif model_name == "Wave Equation"
        if haskey(pd, "space_time")
            st = pd["space_time"]
            raw_x = st["x"]
            raw_y = st["y"]
            raw_z = st["z"]
            step_x = max(1, length(raw_x) ÷ 40)
            step_y = max(1, length(raw_y) ÷ 40)
            sub_x = raw_x[1:step_x:end]
            sub_y = raw_y[1:step_y:end]
            sub_z = [raw_z[i][1:step_x:end] for i in 1:step_y:length(raw_y)]
            push!(traces, Dict{String, Any}(
                "x" => sub_x,
                "y" => sub_y,
                "z" => sub_z,
                "type" => "surface",
                "colorscale" => colorscale,
                "name" => "Wave Surface u(x,t)"
            ))
        end
        layout["title"] = "Wave Equation: 3D Spatiotemporal Wave Surface"
        layout["scene"]["xaxis"]["title"] = "Time t (s)"
        layout["scene"]["yaxis"]["title"] = "Space x (m)"
        layout["scene"]["zaxis"]["title"] = "Amplitude u(x,t)"
        
    elseif model_name == "Heat Equation"
        if haskey(pd, "space_time")
            st = pd["space_time"]
            raw_x = st["x"]
            raw_y = st["y"]
            raw_z = st["z"]
            step_x = max(1, length(raw_x) ÷ 40)
            step_y = max(1, length(raw_y) ÷ 40)
            sub_x = raw_x[1:step_x:end]
            sub_y = raw_y[1:step_y:end]
            sub_z = [raw_z[i][1:step_x:end] for i in 1:step_y:length(raw_y)]
            push!(traces, Dict{String, Any}(
                "x" => sub_x,
                "y" => sub_y,
                "z" => sub_z,
                "type" => "surface",
                "colorscale" => (colorscale == "Viridis" ? "Turbo" : colorscale),
                "name" => "Thermal Surface T(x,t)"
            ))
        end
        layout["title"] = "Heat Equation: 3D Temperature Diffusion Surface"
        layout["scene"]["xaxis"]["title"] = "Time t (s)"
        layout["scene"]["yaxis"]["title"] = "Space x (m)"
        layout["scene"]["zaxis"]["title"] = "Temperature (°C)"
        
    elseif model_name == "Orbital Mechanics"
        haskey(pd, "orbit_3d") && push!(traces, pd["orbit_3d"])
        haskey(pd, "central_body") && push!(traces, pd["central_body"])
        
        if haskey(pd, "orbit_3d")
            x_orb = pd["orbit_3d"]["x"]
            y_orb = pd["orbit_3d"]["y"]
            r_max = max(maximum(abs.(x_orb)), maximum(abs.(y_orb)))
            angles = range(0, 2*pi, length=60)
            push!(traces, Dict{String, Any}(
                "x" => [r_max * cos(a) for a in angles],
                "y" => [r_max * sin(a) for a in angles],
                "z" => zeros(60),
                "type" => "scatter3d", "mode" => "lines",
                "name" => "Reference Plane",
                "line" => Dict("color" => "rgba(56, 189, 248, 0.35)", "dash" => "dot", "width" => 2)
            ))
        end
        layout["title"] = "Orbital Mechanics: 3D Keplerian Celestial Trajectory"
        layout["scene"]["xaxis"]["title"] = "X (m)"
        layout["scene"]["yaxis"]["title"] = "Y (m)"
        layout["scene"]["zaxis"]["title"] = "Z (m)"
        
    elseif model_name == "Electric Field"
        haskey(pd, "trajectory_3d") && push!(traces, pd["trajectory_3d"])
        haskey(pd, "charges") && push!(traces, pd["charges"])
        haskey(pd, "electric_field") && push!(traces, pd["electric_field"])
        layout["title"] = "Electric Field: 3D Particle Orbit & Vector Field"
        layout["scene"]["xaxis"]["title"] = "X (m)"
        layout["scene"]["yaxis"]["title"] = "Y (m)"
        layout["scene"]["zaxis"]["title"] = "Z (m)"
        
    elseif model_name == "Fluid Dynamics"
        haskey(pd, "velocity_field") && push!(traces, pd["velocity_field"])
        if haskey(pd, "streamfunction")
            sf = pd["streamfunction"]
            push!(traces, Dict{String, Any}(
                "x" => sf["x"], "y" => sf["y"], "z" => sf["z"],
                "type" => "surface", "colorscale" => colorscale,
                "opacity" => 0.85, "name" => "Streamfunction Surface"
            ))
        end
        layout["title"] = "Fluid Dynamics: 3D Velocity Cones & Streamfunction Surface"
        layout["scene"]["xaxis"]["title"] = "X (m)"
        layout["scene"]["yaxis"]["title"] = "Y (m)"
        layout["scene"]["zaxis"]["title"] = "Z (Velocity/Stream)"
        
    elseif model_name == "Quantum Mechanics"
        if haskey(pd, "probability_density")
            x_q = pd["probability_density"]["x"]
            prob_d = pd["probability_density"]["y"]
            psi_r = haskey(pd, "wavefunction_real") ? pd["wavefunction_real"]["y"] : prob_d
            psi_i = haskey(pd, "wavefunction_imag") ? pd["wavefunction_imag"]["y"] : zeros(length(x_q))
            
            # 3D Complex Phase Helix (Electric Cyan)
            push!(traces, Dict{String, Any}(
                "x" => x_q, "y" => psi_r, "z" => psi_i,
                "type" => "scatter3d", "mode" => "lines",
                "name" => "Complex Wavefunction (x, Re, Im)",
                "line" => Dict("color" => "#00f5ff", "width" => 6)
            ))
            
            # Ground Probability Density Projection (Neon Coral)
            push!(traces, Dict{String, Any}(
                "x" => x_q, "y" => prob_d, "z" => zeros(length(x_q)),
                "type" => "scatter3d", "mode" => "lines",
                "name" => "Probability Density |ψ|²",
                "line" => Dict("color" => "#ff2a6d", "width" => 3, "dash" => "dot")
            ))
        end
        layout["title"] = "Quantum Mechanics: 3D Complex Wavefunction Helix & |ψ|²"
        layout["scene"]["xaxis"]["title"] = "Space x (m)"
        layout["scene"]["yaxis"]["title"] = "Re(ψ) / |ψ|²"
        layout["scene"]["zaxis"]["title"] = "Im(ψ)"
        
    elseif model_name == "Thermodynamics"
        nR = 8.314 # 1 mole
        v_grid = range(0.005, 0.05, length=20)
        t_grid = range(200.0, 500.0, length=20)
        p_matrix = [ [nR * temp / vol for temp in t_grid] for vol in v_grid ]
        
        push!(traces, Dict{String, Any}(
            "x" => collect(v_grid),
            "y" => collect(t_grid),
            "z" => p_matrix,
            "type" => "surface",
            "colorscale" => colorscale,
            "opacity" => 0.75,
            "name" => "PVT State Surface"
        ))
        
        if haskey(pd, "pv_diagram")
            vol_sim = pd["pv_diagram"]["x"]
            p_sim = pd["pv_diagram"]["y"]
            t_sim = (p_sim .* vol_sim) ./ nR
            push!(traces, Dict{String, Any}(
                "x" => vol_sim, "y" => t_sim, "z" => p_sim,
                "type" => "scatter3d", "mode" => "lines+markers",
                "name" => "Process Path",
                "line" => Dict("color" => "#00f5ff", "width" => 6),
                "marker" => Dict("size" => 4, "color" => "#ff2a6d")
            ))
        end
        layout["title"] = "Thermodynamics: 3D PVT State Surface & Path"
        layout["scene"]["xaxis"]["title"] = "Volume V (m³)"
        layout["scene"]["yaxis"]["title"] = "Temperature T (K)"
        layout["scene"]["zaxis"]["title"] = "Pressure P (Pa)"
    end
    
    return Dict{String, Any}(
        "traces" => traces,
        "layout" => layout
    )
end

# Main simulation runner with type sanitization and theme awareness
function run_model_simulation(model_name::String, params_dict::AbstractDict, selected_plot_type::String; 
                              dark_mode::Bool = false,
                              preset_3d::String = "isometric",
                              colorscale_3d::String = "Viridis")
    info = get_model_info(model_name)
    if info === nothing
        error("Model '$(model_name)' not found in registered models.")
    end
    
    # Strictly sanitize and coerce types to prevent runtime errors
    clean_params = sanitize_parameters(model_name, params_dict)
    
    simulate_func = info["simulate"]
    result = simulate_func(clean_params)
    
    # Get plot data and layout with theme styling
    plot_info = get_traces_and_layout(model_name, result, selected_plot_type; dark_mode = dark_mode)
    sim_3d = get_3d_traces_and_layout(model_name, result; dark_mode = dark_mode, preset = preset_3d, colorscale = colorscale_3d)
    
    # Extract animation frames if present
    anim_frames = Vector{Dict{String, Any}}()
    if haskey(result.plot_data, "animation_frames") && isa(result.plot_data["animation_frames"], AbstractVector)
        for f in result.plot_data["animation_frames"]
            if isa(f, Dict)
                push!(anim_frames, Dict{String, Any}(f))
            end
        end
    end
    
    # Format metadata items
    metadata_items = Vector{Dict{String, Any}}()
    results_text = "### Simulation: $(result.model_name)\n\n"
    for (k, v) in result.metadata
        f_val = format_value(v)
        label_text = titlecase(replace(string(k), "_" => " "))
        push!(metadata_items, Dict{String, Any}("label" => label_text, "value" => f_val))
        results_text *= "- **$(label_text)**: `$(f_val)`\n"
    end
    
    return Dict{String, Any}(
        "raw_result" => result,
        "traces" => plot_info["traces"],
        "layout" => plot_info["layout"],
        "traces_3d" => sim_3d["traces"],
        "layout_3d" => sim_3d["layout"],
        "is_3d" => plot_info["is_3d"],
        "animation_frames" => anim_frames,
        "results_text" => results_text,
        "metadata_items" => metadata_items
    )
end

export MODELS, CATEGORIES
export get_model_info, get_models_for_category, get_parameter_items, sanitize_parameters
export get_plot_types_for_model, get_traces_and_layout, get_3d_traces_and_layout, run_model_simulation

end # module
