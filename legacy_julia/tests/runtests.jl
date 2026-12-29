using Test
using Genie

# Load the main package
push!(LOAD_PATH, joinpath(@__DIR__, "..", "src"))
include(joinpath(@__DIR__, "..", "src", "PhysicsModelling.jl"))
using .PhysicsModelling

@testset "Physics Modelling Test Suite" begin

    @testset "Physics Models Parameter Utilities" begin
        params = ProjectileMotion.PROJECTILE_PARAMS
        @test params.name == "Projectile Motion"
        @test haskey(params.defaults, "initial_velocity")
        
        defaults = PhysicsModels.get_default_values(params)
        @test defaults["initial_velocity"] == 20.0
        
        valid, msg = PhysicsModels.validate_parameters(params, defaults)
        @test valid == true
    end

    @testset "Individual Physics Model Simulations" begin
        # 1. Projectile Motion
        let
            p = PhysicsModels.get_default_values(ProjectileMotion.PROJECTILE_PARAMS)
            res = ProjectileMotion.simulate(p)
            @test isa(res, PhysicsModels.SimulationResult)
            @test length(res.time_points) > 10
            @test res.metadata["range"] > 0
            @test res.metadata["max_height"] > 0
        end

        # 2. Pendulum
        let
            p = PhysicsModels.get_default_values(Pendulum.PENDULUM_PARAMS)
            res = Pendulum.simulate(p)
            @test isa(res, PhysicsModels.SimulationResult)
            @test length(res.time_points) > 50
            @test haskey(res.metadata, "period")
        end

        # 3. Spring-Mass System
        let
            p = PhysicsModels.get_default_values(SpringMass.SPRING_MASS_PARAMS)
            res = SpringMass.simulate(p)
            @test isa(res, PhysicsModels.SimulationResult)
            @test length(res.time_points) > 50
            @test haskey(res.metadata, "natural_frequency")
        end

        # 4. Wave Equation
        let
            for disp in ["sin(pi*x)", "gaussian", "triangle"]
                p = copy(PhysicsModels.get_default_values(WaveEquation.WAVE_PARAMS))
                p["initial_displacement"] = disp
                p["nx"] = 50
                res = WaveEquation.simulate(p)
                @test isa(res, PhysicsModels.SimulationResult)
                @test length(res.time_points) > 10
                @test haskey(res.plot_data, "animation_frames")
                @test haskey(res.plot_data, "space_time")
            end
        end

        # 5. Heat Equation
        let
            for init_t in ["sin(pi*x)", "gaussian", "step", "uniform"]
                p = copy(PhysicsModels.get_default_values(HeatEquation.HEAT_PARAMS))
                p["initial_temperature"] = init_t
                p["nx"] = 50
                res = HeatEquation.simulate(p)
                @test isa(res, PhysicsModels.SimulationResult)
                @test length(res.time_points) > 10
                @test haskey(res.plot_data, "animation_frames")
                @test haskey(res.plot_data, "space_time")
            end
        end

        # 6. Orbital Mechanics
        let
            p = PhysicsModels.get_default_values(OrbitalMechanics.ORBITAL_PARAMS)
            res = OrbitalMechanics.simulate(p)
            @test isa(res, PhysicsModels.SimulationResult)
            @test length(res.time_points) > 50
            @test haskey(res.metadata, "orbital_energy")
            @test res.metadata["orbital_energy"] < 0  # Bound orbit
            @test haskey(res.plot_data, "orbit_3d")
        end

        # 7. Electric Field
        let
            for cfg in ["dipole", "single_positive", "single_negative", "quadrupole", "parallel_plates"]
                p = copy(PhysicsModels.get_default_values(ElectricField.EFIELD_PARAMS))
                p["charge_config"] = cfg
                res = ElectricField.simulate(p)
                @test isa(res, PhysicsModels.SimulationResult)
                @test length(res.time_points) > 10
                @test haskey(res.plot_data, "trajectory_3d")
                @test haskey(res.plot_data, "electric_field")
            end
        end

        # 8. Fluid Dynamics
        let
            p = PhysicsModels.get_default_values(FluidDynamics.FLUID_PARAMS)
            res = FluidDynamics.simulate(p)
            @test isa(res, PhysicsModels.SimulationResult)
            @test length(res.time_points) > 10
            @test haskey(res.plot_data, "vorticity")
            @test haskey(res.plot_data, "streamfunction")
            @test haskey(res.plot_data, "velocity_field")
        end

        # 9. Quantum Mechanics
        let
            p = PhysicsModels.get_default_values(QuantumMechanics.QUANTUM_PARAMS)
            res = QuantumMechanics.simulate(p)
            @test isa(res, PhysicsModels.SimulationResult)
            @test length(res.time_points) > 10
            @test haskey(res.metadata, "ground_state_energy")
            @test haskey(res.plot_data, "probability_density")
            @test haskey(res.plot_data, "energy_levels")
        end

        # 10. Thermodynamics (all 4 processes)
        let
            for proc in ["isothermal", "adiabatic", "isobaric", "isochoric"]
                p = copy(PhysicsModels.get_default_values(Thermodynamics.THERMO_PARAMS))
                p["process"] = proc
                res = Thermodynamics.simulate(p)
                @test isa(res, PhysicsModels.SimulationResult)
                @test length(res.time_points) > 10
                @test haskey(res.metadata, "work_done")
                @test haskey(res.plot_data, "pv_diagram")
            end
        end
    end

    @testset "UI Logic and Orchestration" begin
        # Check all models registered
        @test length(PhysicsUI.MODELS) == 10
        @test length(PhysicsUI.CATEGORIES) == 7
        @test length(PhysicsUI.get_models_for_category("All Models")) == 10

        # Test parameter sanitization (string to float/int coercion)
        proj_sanitized = PhysicsUI.sanitize_parameters("Projectile Motion", Dict("initial_velocity" => "35.5", "launch_angle" => "60"))
        @test proj_sanitized["initial_velocity"] isa Float64
        @test proj_sanitized["initial_velocity"] == 35.5
        @test proj_sanitized["launch_angle"] isa Float64
        @test proj_sanitized["launch_angle"] == 60.0

        wave_sanitized = PhysicsUI.sanitize_parameters("Wave Equation", Dict("nx" => "75", "initial_displacement" => "gaussian"))
        @test wave_sanitized["nx"] isa Int
        @test wave_sanitized["nx"] == 75
        @test wave_sanitized["initial_displacement"] isa String
        @test wave_sanitized["initial_displacement"] == "gaussian"

        # Test vector parameter sanitization (e.g. Electric Field positions and velocities)
        efield_sanitized = PhysicsUI.sanitize_parameters("Electric Field", Dict("initial_position" => "[0.15, 0.0, 0.0]", "initial_velocity" => "0.0, 500000.0, 0.0"))
        @test efield_sanitized["initial_position"] isa Vector{Float64}
        @test efield_sanitized["initial_position"] == [0.15, 0.0, 0.0]
        @test efield_sanitized["initial_velocity"] isa Vector{Float64}
        @test efield_sanitized["initial_velocity"] == [0.0, 500000.0, 0.0]

        # Check parameter items generation for every model
        for (mname, minfo) in PhysicsUI.MODELS
            items = PhysicsUI.get_parameter_items(mname)
            @test !isempty(items)
            @test all(haskey(item, "name") && haskey(item, "value") for item in items)
            
            plot_types = PhysicsUI.get_plot_types_for_model(mname)
            @test !isempty(plot_types)
            
            # Test running simulation via PhysicsUI (light and dark mode)
            defaults = PhysicsModels.get_default_values(minfo["params"])
            sim_data = PhysicsUI.run_model_simulation(mname, defaults, first(plot_types); dark_mode = false)
            @test haskey(sim_data, "traces")
            @test haskey(sim_data, "layout")
            @test haskey(sim_data, "traces_3d")
            @test haskey(sim_data, "layout_3d")
            @test haskey(sim_data, "results_text")
            @test haskey(sim_data, "metadata_items")
            @test length(sim_data["traces"]) > 0
            @test length(sim_data["traces_3d"]) > 0
            @test sim_data["layout"]["plot_bgcolor"] in ["#f8fafc", "#050b17", "#081326", "#090e1a"]

            # Test 3D traces and camera presets
            sim_3d_iso = PhysicsUI.get_3d_traces_and_layout(mname, sim_data["raw_result"]; dark_mode = false, preset = "isometric")
            @test !isempty(sim_3d_iso["traces"])
            @test haskey(sim_3d_iso["layout"], "scene")

            sim_3d_top = PhysicsUI.get_3d_traces_and_layout(mname, sim_data["raw_result"]; dark_mode = true, preset = "top")
            @test sim_3d_top["layout"]["scene"]["camera"]["eye"]["z"] > 2.0

            sim_dark = PhysicsUI.run_model_simulation(mname, defaults, first(plot_types); dark_mode = true)
            @test sim_dark["layout"]["plot_bgcolor"] in ["#0f172a", "#050b17", "#081326", "#090e1a"]

            # Test model switch safety: passing result from another model does not crash
            proj_result = PhysicsUI.run_model_simulation("Projectile Motion", Dict{String,Any}(), "Trajectory (X vs Y)")["raw_result"]
            mismatch_2d = PhysicsUI.get_traces_and_layout(mname, proj_result, first(plot_types))
            @test mismatch_2d isa Dict
            mismatch_3d = PhysicsUI.get_3d_traces_and_layout(mname, proj_result)
            @test mismatch_3d isa Dict
        end
    end

    @testset "Genie Page UI Generation" begin
        html = PhysicsModelling.ui()
        html_str = string(html)
        @test occursin("q-layout", html_str)
        @test occursin("Physics Modelling Lab", html_str)
        @test occursin("q-toolbar", html_str)
        @test occursin("plotly", html_str)
        @test occursin("K.S.Chandra 2026", html_str)
        @test occursin("Citations & References", html_str)
        
        # Theme control buttons (System, Light, Dark)
        @test occursin("System", html_str)
        @test occursin("Light", html_str)
        @test occursin("Dark", html_str)
        
        # 3D Panel and View Switcher tabs
        @test occursin("2D Plots", html_str)
        @test occursin("3D Panel", html_str)
        @test occursin("Split (2D + 3D)", html_str)
        
        # 3D Panel UI module check
        ui_3d = Panel3D.panel_3d_ui()
        @test occursin("3D Simulation Panel", string(ui_3d))

        # Simulation Speed Control check
        ui_sim_ctrl = SimulationController.simulation_controller_ui()
        @test occursin("Simulation Speed", string(ui_sim_ctrl))
        @test occursin("sim_speed", string(ui_sim_ctrl))
    end

    @testset "Network & Server Utilities" begin
        # Test port availability checker
        @test PhysicsModelling.is_port_free("127.0.0.1", 59999) == true
        
        # Test Genie routes registration
        routes = Genie.Router.routes()
        paths = [r.path for r in routes]
        @test "/" in paths
        @test "/health" in paths
    end

end
