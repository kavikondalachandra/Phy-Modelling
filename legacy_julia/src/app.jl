"""
app.jl - Main Physics Modelling Web Application
Concept & Design by K.S.Chandra 2026
"""

using Genie, GenieFramework
using Stipple, StippleUI, StipplePlotly
using Dates, JSON3, Printf, Sockets

import Genie.Renderer.Html: div, span, label, p, h1, h2, h3, h4, h5, h6

# Initial default simulation state for instant visualization
const INITIAL_PARAM_ITEMS = PhysicsUI.get_parameter_items("Projectile Motion")
const INITIAL_PARAMS_DICT = Dict{String, Any}(p["name"] => p["value"] for p in INITIAL_PARAM_ITEMS)
const INITIAL_SIM_DATA = PhysicsUI.run_model_simulation("Projectile Motion", INITIAL_PARAMS_DICT, "Trajectory (X vs Y)"; dark_mode = true)

# Reactive model definition
@app begin
    @in selected_category = "All Models"
    @in selected_model = "Projectile Motion"
    @in category_options = vcat(["All Models"], PhysicsUI.CATEGORIES)
    @in model_options = PhysicsUI.get_models_for_category("All Models")
    
    @in param_items = INITIAL_PARAM_ITEMS
    @in plot_types = PhysicsUI.get_plot_types_for_model("Projectile Motion")
    @in selected_plot_type = "Trajectory (X vs Y)"
    
    @in run_sim_btn = false
    @in stop_sim_btn = false
    @in reset_params_btn = false
    @in export_results_btn = false
    @in show_about = false
    
    @out running = false
    @out simulation_progress = 1.0
    @out simulation_status = "Simulation ready: Projectile Motion"
    @out results_text = INITIAL_SIM_DATA["results_text"]
    @out results_metadata = INITIAL_SIM_DATA["metadata_items"]
    
    @out plot_traces = INITIAL_SIM_DATA["traces"]
    @out plot_layout = INITIAL_SIM_DATA["layout"]
    @out is_3d_plot = INITIAL_SIM_DATA["is_3d"]
    @out plot_3d_traces = INITIAL_SIM_DATA["traces_3d"]
    @out plot_3d_layout = INITIAL_SIM_DATA["layout_3d"]
    
    # 3D Panel and View Navigation
    @in active_view = "2d"
    @in selected_3d_preset = "isometric"
    @in selected_3d_colorscale = "Viridis"
    
    # Animation and simulation speed state
    @in sim_speed = 1.0
    @in anim_frame = 1
    @in anim_playing = false
    @in anim_play_btn = false
    @in anim_prev_btn = false
    @in anim_next_btn = false
    @out anim_total_frames = length(INITIAL_SIM_DATA["animation_frames"])
    @private anim_frames = INITIAL_SIM_DATA["animation_frames"]
    @private current_sim_result = INITIAL_SIM_DATA["raw_result"]
    
    # Theme & Appearance controls: Dark by default (comfortable scientific slate)
    @in theme_mode = "dark"
    @in dark_mode = true
    @in sidebar_open = true
    
    # Category selection handler
    @onchange selected_category begin
        models = PhysicsUI.get_models_for_category(selected_category)
        model_options = models
        if !(selected_model in models) && !isempty(models)
            selected_model = first(models)
        end
    end
    
    # Model selection handler
    @onchange selected_model begin
        info = PhysicsUI.get_model_info(selected_model)
        if info !== nothing && selected_category != "All Models"
            cat = info["category"]
            if selected_category != cat
                selected_category = cat
                model_options = PhysicsUI.get_models_for_category(cat)
            end
        end
        param_items = PhysicsUI.get_parameter_items(selected_model)
        plot_types = PhysicsUI.get_plot_types_for_model(selected_model)
        selected_plot_type = isempty(plot_types) ? "Default" : first(plot_types)
        
        # Auto-run simulation with default parameters for instant visualization
        try
            params = Dict{String, Any}(p["name"] => p["value"] for p in param_items)
            sim_data = PhysicsUI.run_model_simulation(selected_model, params, selected_plot_type; dark_mode = dark_mode, preset_3d = selected_3d_preset, colorscale_3d = selected_3d_colorscale)
            current_sim_result = sim_data["raw_result"]
            plot_traces = sim_data["traces"]
            plot_layout = sim_data["layout"]
            plot_3d_traces = sim_data["traces_3d"]
            plot_3d_layout = sim_data["layout_3d"]
            results_text = sim_data["results_text"]
            results_metadata = sim_data["metadata_items"]
            anim_frames = sim_data["animation_frames"]
            anim_total_frames = length(anim_frames)
            anim_frame = 1
            anim_playing = false
            is_3d_plot = sim_data["is_3d"]
            simulation_status = "Ready: $(selected_model)"
        catch err
            simulation_status = "Error initializing $(selected_model): $(err)"
            results_text = "Initialization failed:\n\n$(err)"
            @error "Model simulation failed on switch" exception=err
        end
    end
    
    # Reset parameters handler
    @onbutton reset_params_btn begin
        param_items = PhysicsUI.get_parameter_items(selected_model)
        try
            params = Dict{String, Any}(p["name"] => p["value"] for p in param_items)
            sim_data = PhysicsUI.run_model_simulation(selected_model, params, selected_plot_type; dark_mode = dark_mode, preset_3d = selected_3d_preset, colorscale_3d = selected_3d_colorscale)
            current_sim_result = sim_data["raw_result"]
            plot_traces = sim_data["traces"]
            plot_layout = sim_data["layout"]
            plot_3d_traces = sim_data["traces_3d"]
            plot_3d_layout = sim_data["layout_3d"]
            results_text = sim_data["results_text"]
            results_metadata = sim_data["metadata_items"]
            anim_frames = sim_data["animation_frames"]
            anim_total_frames = length(anim_frames)
            anim_frame = 1
            anim_playing = false
            is_3d_plot = sim_data["is_3d"]
            simulation_status = "Parameters reset to defaults and simulation re-run"
        catch err
            simulation_status = "Parameters reset to defaults"
        end
    end
    
    # Simulation execution handler
    @onbutton run_sim_btn begin
        running = true
        simulation_status = "Computing simulation for $(selected_model)..."
        simulation_progress = 0.3
        
        try
            # Convert parameter list to dictionary
            params = Dict{String, Any}()
            for item in param_items
                params[string(item["name"])] = item["value"]
            end
            
            sim_data = PhysicsUI.run_model_simulation(selected_model, params, selected_plot_type; dark_mode = dark_mode, preset_3d = selected_3d_preset, colorscale_3d = selected_3d_colorscale)
            current_sim_result = sim_data["raw_result"]
            plot_traces = sim_data["traces"]
            plot_layout = sim_data["layout"]
            plot_3d_traces = sim_data["traces_3d"]
            plot_3d_layout = sim_data["layout_3d"]
            results_text = sim_data["results_text"]
            results_metadata = sim_data["metadata_items"]
            anim_frames = sim_data["animation_frames"]
            anim_total_frames = length(anim_frames)
            anim_frame = 1
            is_3d_plot = sim_data["is_3d"]
            
            simulation_progress = 1.0
            simulation_status = "Simulation completed successfully!"
        catch err
            simulation_status = "Error: $(err)"
            results_text = "Simulation failed with error:\n\n$(err)\n\nTip: Click 'Reset' to restore valid default parameters."
            @error "Simulation execution failed" exception=err
        finally
            running = false
        end
    end
    
    # Stop simulation handler
    @onbutton stop_sim_btn begin
        running = false
        simulation_status = "Simulation stopped by user"
    end
    
    # Plot type switch handler
    @onchange selected_plot_type begin
        if current_sim_result !== nothing && current_sim_result.model_name == selected_model
            plot_info = PhysicsUI.get_traces_and_layout(selected_model, current_sim_result, selected_plot_type; dark_mode = dark_mode)
            plot_traces = plot_info["traces"]
            plot_layout = plot_info["layout"]
            is_3d_plot = plot_info["is_3d"]
        end
    end
    
    # Theme mode selection handler (System / Light / Dark)
    @onchange theme_mode begin
        if theme_mode == "light"
            dark_mode = false
        elseif theme_mode == "dark"
            dark_mode = true
        end
    end
    
    # Dark mode toggle handler
    @onchange dark_mode begin
        if current_sim_result !== nothing && current_sim_result.model_name == selected_model
            plot_info = PhysicsUI.get_traces_and_layout(selected_model, current_sim_result, selected_plot_type; dark_mode = dark_mode)
            plot_traces = plot_info["traces"]
            plot_layout = plot_info["layout"]
            is_3d_plot = plot_info["is_3d"]
            
            sim_3d = PhysicsUI.get_3d_traces_and_layout(selected_model, current_sim_result; dark_mode = dark_mode, preset = selected_3d_preset, colorscale = selected_3d_colorscale)
            plot_3d_traces = sim_3d["traces"]
            plot_3d_layout = sim_3d["layout"]
        end
    end
    
    # 3D Camera preset handler
    @onchange selected_3d_preset begin
        if current_sim_result !== nothing && current_sim_result.model_name == selected_model
            sim_3d = PhysicsUI.get_3d_traces_and_layout(selected_model, current_sim_result; dark_mode = dark_mode, preset = selected_3d_preset, colorscale = selected_3d_colorscale)
            plot_3d_traces = sim_3d["traces"]
            plot_3d_layout = sim_3d["layout"]
        end
    end
    
    # 3D Colorscale handler
    @onchange selected_3d_colorscale begin
        if current_sim_result !== nothing && current_sim_result.model_name == selected_model
            sim_3d = PhysicsUI.get_3d_traces_and_layout(selected_model, current_sim_result; dark_mode = dark_mode, preset = selected_3d_preset, colorscale = selected_3d_colorscale)
            plot_3d_traces = sim_3d["traces"]
            plot_3d_layout = sim_3d["layout"]
        end
    end
    
    # Animation frame navigation
    @onchange anim_frame begin
        if anim_total_frames > 0 && 1 <= anim_frame <= anim_total_frames
            plot_traces = [anim_frames[anim_frame]]
        end
    end
    
    @onbutton anim_prev_btn begin
        if anim_frame > 1
            anim_frame -= 1
        end
    end
    
    @onbutton anim_next_btn begin
        if anim_frame < anim_total_frames
            anim_frame += 1
        end
    end
    
    @onbutton anim_play_btn begin
        anim_playing = !anim_playing
    end
    
    # Simulation speed handler
    @onchange sim_speed begin
        simulation_status = "Simulation speed set to $(sim_speed)x"
    end
    
    # Export results handler
    @onbutton export_results_btn begin
        if current_sim_result !== nothing
            timestamp = Dates.format(now(), "yyyymmdd_HHMMSS")
            filename = "physics_results_$(replace(lowercase(selected_model), ' ' => '_'))_$(timestamp).json"
            
            export_dict = Dict{String, Any}(
                "concept_and_design" => "K.S.Chandra 2026",
                "model" => selected_model,
                "timestamp" => string(now()),
                "parameters" => Dict{String, Any}(p["name"] => p["value"] for p in param_items),
                "metadata" => current_sim_result.metadata,
                "time_points" => current_sim_result.time_points
            )
            
            try
                open(filename, "w") do io
                    JSON3.pretty(io, export_dict)
                end
                simulation_status = "Exported results to $(filename)"
            catch e
                simulation_status = "Export failed: $(e)"
            end
        end
    end
end

# Main UI layout
function ui()
    [
        quasar(:layout, view = "hHh lpR fFf", class = "body--dark bg-dark text-white", [
            # Header
            quasar(:header, elevated = true, class = "bg-primary text-white", [
                quasar(:toolbar, [
                    quasar(:toolbar__title, [
                        quasar(:avatar, [quasar(:icon, name = "science", size = "md")]),
                        span("  Physics Modelling Lab", class = "text-h6 text-weight-bold q-ml-sm"),
                        span("Concept & Design by K.S.Chandra 2026", class = "text-caption text-grey-4 q-ml-md gt-sm")
                    ]),
                    quasar(:space),
                    # About & References modal button
                    quasar(:btn,
                        dense = true,
                        flat = true,
                        round = true,
                        icon = "info",
                        @click("show_about = true"),
                        tooltip = "About & References"
                    ),
                    # Theme control buttons: System, Light, and Dark
                    quasar(:btn__group,
                        rounded = true,
                        dense = true,
                        outline = true,
                        class = "q-mr-sm bg-primary",
                        [
                            quasar(:btn,
                                dense = true,
                                size = "sm",
                                icon = "brightness_auto",
                                label = "System",
                                class = "text-weight-bold",
                                var":color" = "theme_mode === 'system' ? 'amber-5' : 'white'",
                                var":flat" = "theme_mode !== 'system'",
                                @click("theme_mode = 'system'; dark_mode = (window.matchMedia && window.matchMedia('(prefers-color-scheme: dark)').matches); if (window.Quasar) Quasar.Dark.set('auto');"),
                                tooltip = "Follow System Theme"
                            ),
                            quasar(:btn,
                                dense = true,
                                size = "sm",
                                icon = "light_mode",
                                label = "Light",
                                class = "text-weight-bold",
                                var":color" = "theme_mode === 'light' ? 'amber-5' : 'white'",
                                var":flat" = "theme_mode !== 'light'",
                                @click("theme_mode = 'light'; dark_mode = false; if (window.Quasar) Quasar.Dark.set(false);"),
                                tooltip = "Force Light Theme"
                            ),
                            quasar(:btn,
                                dense = true,
                                size = "sm",
                                icon = "dark_mode",
                                label = "Dark",
                                class = "text-weight-bold",
                                var":color" = "theme_mode === 'dark' ? 'amber-5' : 'white'",
                                var":flat" = "theme_mode !== 'dark'",
                                @click("theme_mode = 'dark'; dark_mode = true; if (window.Quasar) Quasar.Dark.set(true);"),
                                tooltip = "Force Dark Theme"
                            )
                        ]
                    ),
                    # Toggle sidebar button
                    quasar(:btn,
                        dense = true,
                        flat = true,
                        round = true,
                        icon = "menu",
                        @click("sidebar_open = !sidebar_open")
                    )
                ])
            ]),
            
            # Left Sidebar
            quasar(:drawer,
                v__model = "sidebar_open",
                side = "left",
                bordered = true,
                width = 380,
                var":class" = "dark_mode ? 'app-drawer-dark q-pa-sm' : 'app-drawer-light q-pa-sm'",
                [
                    quasar(:scroll__area, style = "height: calc(100vh - 65px);", [
                        # Model Selector Card
                        card(var":class" = "dark_mode ? 'app-card-dark q-mb-sm shadow-1' : 'app-card-light q-mb-sm shadow-1'", [
                            card_section([
                                div(class = "text-subtitle1 text-weight-bold q-mb-sm text-primary", "Select Model"),
                                div(class = "q-mb-sm", [
                                    label(var":class" = "dark_mode ? 'text-caption text-weight-medium text-grey-4' : 'text-caption text-weight-medium text-grey-8'", "Category Filter"),
                                    quasar(:select,
                                        v__model = "selected_category",
                                        var":options" = "category_options",
                                        dense = true,
                                        outlined = true,
                                        options__dense = true,
                                        behavior = "menu",
                                        popup__content__class = "custom-select-menu",
                                        var":dark" = "dark_mode"
                                    )
                                ]),
                                div(class = "q-mb-xs", [
                                    label(var":class" = "dark_mode ? 'text-caption text-weight-medium text-grey-4' : 'text-caption text-weight-medium text-grey-8'", "Physics Model"),
                                    quasar(:select,
                                        v__model = "selected_model",
                                        var":options" = "model_options",
                                        dense = true,
                                        outlined = true,
                                        options__dense = true,
                                        behavior = "menu",
                                        popup__content__class = "custom-select-menu",
                                        var":dark" = "dark_mode"
                                    )
                                ])
                            ])
                        ]),
                        
                        # Simulation Control Card
                        SimulationController.simulation_controller_ui(),
                        
                        # Parameter Inputs Card
                        ParameterPanel.parameter_panel_ui(),
                        
                        # Credits & References Footer Card in Sidebar
                        card(var":class" = "dark_mode ? 'app-card-dark q-mt-sm shadow-1 text-center' : 'app-card-light q-mt-sm shadow-1 text-center'", [
                            card_section(class = "q-pa-sm", [
                                div(var":class" = "dark_mode ? 'text-caption text-weight-bold text-grey-2' : 'text-caption text-weight-bold text-grey-9'", "Physics Modelling Lab"),
                                div(var":class" = "dark_mode ? 'text-caption text-grey-4 q-mb-xs' : 'text-caption text-grey-7 q-mb-xs'", "Concept & Design by K.S.Chandra 2026"),
                                quasar(:btn,
                                    label = "Citations & References",
                                    icon = "menu_book",
                                    size = "xs",
                                    color = "primary",
                                    flat = true,
                                    dense = true,
                                    @click("show_about = true")
                                )
                            ])
                        ])
                    ])
                ]
            ),
            
            # Main View Area
            quasar(:page__container, class = "q-pa-md", [
                row(class = "q-col-gutter-md", [
                    # Visualization & 3D Panel Area (8 cols on large screens, 12 on mobile)
                    cell(class = "col-12 col-lg-8", [
                        # View Tabs Switcher (2D Plots | 3D Panel | Split View)
                        div(class = "row items-center justify-between q-mb-sm", [
                            div(class = "col-auto", [
                                quasar(:tabs,
                                    v__model = "active_view",
                                    dense = true,
                                    active__color = "cyan-3",
                                    indicator__color = "cyan-3",
                                    align = "left",
                                    narrow__indicator = true,
                                    class = "rounded-borders shadow-1 text-cyan-2",
                                    style = "background: #0e1c36; border: 1px solid rgba(56, 189, 248, 0.35);",
                                    [
                                        quasar(:tab, name = "2d", icon = "show_chart", label = "2D Plots"),
                                        quasar(:tab, name = "3d", icon = "view_in_ar", label = "3D Panel"),
                                        quasar(:tab, name = "split", icon = "dashboard", label = "Split (2D + 3D)")
                                    ]
                                )
                            ]),
                            div(class = "col-auto gt-xs", [
                                quasar(:badge,
                                    color = "primary",
                                    outline = true,
                                    class = "q-pa-xs text-weight-bold",
                                    "Model: {{ selected_model }}"
                                )
                            ])
                        ]),
                        
                        # Active View Display
                        div(v__if = "active_view === '2d'", [
                            PlotPanel.plot_panel_ui()
                        ]),
                        div(v__else__if = "active_view === '3d'", [
                            Panel3D.panel_3d_ui()
                        ]),
                        div(v__else__if = "active_view === 'split'", class = "q-gutter-y-md", [
                            PlotPanel.plot_panel_ui(),
                            Panel3D.panel_3d_ui()
                        ])
                    ]),
                    # Results Panel (4 cols on large screens, 12 on mobile)
                    cell(class = "col-12 col-lg-4", [
                        ResultsPanel.results_panel_ui()
                    ])
                ])
            ]),
            
            # About & Citations / References Dialog
            quasar(:dialog, v__model = "show_about", [
                card(var":class" = "dark_mode ? 'bg-grey-10 text-white' : 'bg-white text-grey-9'", style = "min-width: 650px; max-width: 900px; max-height: 85vh;", [
                    card_section(class = "row items-center justify-between bg-primary text-white q-py-sm", [
                        div(class = "row items-center", [
                            quasar(:avatar, size = "sm", [quasar(:icon, name = "science")]),
                            span("  Physics Modelling Lab — Citations & References", class = "text-subtitle1 text-weight-bold q-ml-sm")
                        ]),
                        quasar(:btn, icon = "close", flat = true, round = true, dense = true, v__close__popup = true)
                    ]),
                    
                    quasar(:scroll__area, style = "height: 60vh;", class = "q-pa-md", [
                        # Creator Banner
                        card(var":class" = "dark_mode ? 'bg-blue-10 text-cyan-2 q-pa-sm q-mb-md' : 'bg-blue-1 text-primary q-pa-sm q-mb-md'", [
                            div(class = "text-subtitle1 text-weight-bolder", "Concept & Design by K.S.Chandra 2026"),
                            div(var":class" = "dark_mode ? 'text-caption text-grey-3 q-mt-xs' : 'text-caption text-grey-8 q-mt-xs'",
                                "An interactive computational laboratory for physics modelling, numerical differential equation solving, and real-time scientific visualization across mechanics, waves, astrophysics, electromagnetism, fluids, thermodynamics, and quantum systems.")
                        ]),
                        
                        div(var":class" = "dark_mode ? 'text-h6 text-weight-bold text-white q-mb-sm' : 'text-h6 text-weight-bold text-grey-9 q-mb-sm'", "Academic Citations & Literature References"),
                        
                        # 1. Classical Mechanics
                        div(class = "q-mb-md", [
                            div(class = "text-subtitle2 text-weight-bold text-primary", "1. Classical Mechanics & Nonlinear Oscillations"),
                            p(class = "text-caption text-grey-9 q-mb-xs", "• Goldstein, H., Poole, C., & Safko, J. (2002). Classical Mechanics (3rd ed.). Addison-Wesley."),
                            p(class = "text-caption text-grey-9 q-mb-xs", "• Taylor, J. R. (2005). Classical Mechanics. University Science Books."),
                            p(class = "text-caption text-grey-9 q-mb-xs", "• Strogatz, S. H. (2018). Nonlinear Dynamics and Chaos: With Applications to Physics, Biology, Chemistry, and Engineering. CRC Press.")
                        ]),
                        
                        # 2. Celestial Mechanics
                        div(class = "q-mb-md", [
                            div(class = "text-subtitle2 text-weight-bold text-primary", "2. Celestial Mechanics & Astrodynamics"),
                            p(class = "text-caption text-grey-9 q-mb-xs", "• Bate, R. R., Mueller, D. D., & White, J. E. (1971). Fundamentals of Astrodynamics. Dover Publications."),
                            p(class = "text-caption text-grey-9 q-mb-xs", "• Curtis, H. D. (2020). Orbital Mechanics for Engineering Students (4th ed.). Butterworth-Heinemann."),
                            p(class = "text-caption text-grey-9 q-mb-xs", "• Battin, R. H. (1999). An Introduction to the Mathematics and Methods of Astrodynamics. AIAA Education Series.")
                        ]),
                        
                        # 3. Electromagnetism
                        div(class = "q-mb-md", [
                            div(class = "text-subtitle2 text-weight-bold text-primary", "3. Electrodynamics & Potential Fields"),
                            p(class = "text-caption text-grey-9 q-mb-xs", "• Griffiths, D. J. (2017). Introduction to Electrodynamics (4th ed.). Cambridge University Press."),
                            p(class = "text-caption text-grey-9 q-mb-xs", "• Jackson, J. D. (1999). Classical Electrodynamics (3rd ed.). John Wiley & Sons.")
                        ]),
                        
                        # 4. Partial Differential Equations (Wave & Heat)
                        div(class = "q-mb-md", [
                            div(class = "text-subtitle2 text-weight-bold text-primary", "4. Partial Differential Equations (Wave & Heat Transport)"),
                            p(class = "text-caption text-grey-9 q-mb-xs", "• Haberman, R. (2013). Applied Partial Differential Equations with Fourier Series and Boundary Value Problems (5th ed.). Pearson."),
                            p(class = "text-caption text-grey-9 q-mb-xs", "• Strauss, W. A. (2007). Partial Differential Equations: An Introduction (2nd ed.). John Wiley & Sons.")
                        ]),
                        
                        # 5. Fluid Dynamics
                        div(class = "q-mb-md", [
                            div(class = "text-subtitle2 text-weight-bold text-primary", "5. Incompressible Fluid Dynamics & Cavity Flow"),
                            p(class = "text-caption text-grey-9 q-mb-xs", "• Ghia, U., Ghia, K. N., & Shin, C. T. (1982). High-Re solutions for incompressible flow using the Navier-Stokes equations and a multigrid method. Journal of Computational Physics, 48(3), 387–411."),
                            p(class = "text-caption text-grey-9 q-mb-xs", "• Kundu, P. K., Cohen, I. M., & Dowling, D. R. (2015). Fluid Mechanics (6th ed.). Academic Press.")
                        ]),
                        
                        # 6. Quantum Mechanics
                        div(class = "q-mb-md", [
                            div(class = "text-subtitle2 text-weight-bold text-primary", "6. Quantum Mechanics & Wavepacket Evolution"),
                            p(class = "text-caption text-grey-9 q-mb-xs", "• Griffiths, D. J., & Schroeter, D. F. (2018). Introduction to Quantum Mechanics (3rd ed.). Cambridge University Press."),
                            p(class = "text-caption text-grey-9 q-mb-xs", "• Shankar, R. (2011). Principles of Quantum Mechanics (2nd ed.). Springer.")
                        ]),
                        
                        # 7. Thermodynamics
                        div(class = "q-mb-md", [
                            div(class = "text-subtitle2 text-weight-bold text-primary", "7. Thermodynamics & Polytropic Gas Dynamics"),
                            p(class = "text-caption text-grey-9 q-mb-xs", "• Callen, H. B. (1985). Thermodynamics and an Introduction to Thermostatistics (2nd ed.). John Wiley & Sons."),
                            p(class = "text-caption text-grey-9 q-mb-xs", "• Fermi, E. (1956). Thermodynamics. Dover Publications.")
                        ]),
                        
                        # 8. Software & Computational Ecosystem
                        div(class = "q-mb-md", [
                            div(class = "text-subtitle2 text-weight-bold text-primary", "8. Computational Ecosystem & Software"),
                            p(class = "text-caption text-grey-9 q-mb-xs", "• Rackauckas, C., & Nie, Q. (2017). DifferentialEquations.jl – A Performant and Feature-Rich Ecosystem for Solving Differential Equations in Julia. Journal of Open Research Software, 5(1), p. 15. DOI: 10.5334/jors.151."),
                            p(class = "text-caption text-grey-9 q-mb-xs", "• Bezanson, J., Edelman, A., Karpinski, S., & Shah, V. B. (2017). Julia: A fresh approach to numerical computing. SIAM Review, 59(1), 65–98."),
                            p(class = "text-caption text-grey-9 q-mb-xs", "• Salceanu, A. et al. (2020). Genie.jl: The Highly Productive Julia Web Framework."),
                            p(class = "text-caption text-grey-9 q-mb-xs", "• Plotly Technologies Inc. (2015). Collaborative data science. Montreal, QC. https://plot.ly.")
                        ])
                    ]),
                    
                    card_section(var":class" = "dark_mode ? 'row justify-end q-pa-sm bg-grey-9' : 'row justify-end q-pa-sm bg-grey-1'", [
                        quasar(:btn, label = "Close", color = "primary", flat = true, v__close__popup = true)
                    ])
                ])
            ])
        ])
    ]
end

# Application Layout Definition with custom viewport styling and favicon
const APP_LAYOUT = DEFAULT_LAYOUT(
    title = "Physics Modelling Lab — Concept & Design by K.S.Chandra 2026",
    head_content = [
        """
        <link rel="icon" href="data:image/svg+xml,<svg xmlns=%22http://www.w3.org/2000/svg%22 viewBox=%220 0 100 100%22><text y=%22.9em%22 font-size=%2290%22>⚛️</text></svg>">
        <style>
          html, body, .q-layout, .q-page-container {
            margin: 0 !important;
            padding: 0 !important;
            width: 100vw !important;
            height: 100vh !important;
            overflow-x: hidden !important;
            background-color: #060b17 !important;
            background: radial-gradient(circle at 50% 15%, #0e2449 0%, #071022 65%, #040814 100%) !important;
            color: #f8fafc !important;
            font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, Helvetica, Arial, sans-serif;
          }
          body.body--dark, body:not(.body--dark) {
            background-color: #060b17 !important;
            background: radial-gradient(circle at 50% 15%, #0e2449 0%, #071022 65%, #040814 100%) !important;
            color: #f8fafc !important;
          }
          .container {
            max-width: 100% !important;
            width: 100% !important;
            padding: 0 !important;
            margin: 0 !important;
          }
          .row {
            margin: 0 !important;
          }
          .col-12 {
            padding: 0 !important;
            width: 100% !important;
            max-width: 100% !important;
          }
          
          /* Header Styling - Radiant Cosmic Blue with Neon Cyan Glow */
          header.q-header {
            background: linear-gradient(135deg, #070e1b 0%, #0f172a 35%, #0369a1 80%, #0284c7 100%) !important;
            border-bottom: 2px solid #00f0ff !important;
            box-shadow: 0 4px 25px rgba(0, 240, 255, 0.35) !important;
          }

          /* Drawer / Sidebar - Permanent Deep Sapphire */
          .app-drawer-dark, .app-drawer-light, aside.q-drawer {
            background-color: #070e1c !important;
            background: linear-gradient(180deg, #081122 0%, #050b16 100%) !important;
            border-right: 1px solid rgba(56, 189, 248, 0.25) !important;
          }

          /* High-Contrast Luminous Card Styling - Never White */
          .app-card-dark, .app-card-light, .q-card.app-card-dark, .q-card.app-card-light, .q-card {
            background-color: #0d182e !important;
            background: linear-gradient(145deg, #0e1c36 0%, #081224 100%) !important;
            color: #f8fafc !important;
            border: 1px solid rgba(56, 189, 248, 0.35) !important;
            border-radius: 12px !important;
            box-shadow: 0 8px 30px rgba(0, 0, 0, 0.65), inset 0 1px 0 rgba(255, 255, 255, 0.1) !important;
          }

          /* Vibrant Action Button */
          .btn-run-vibrant {
            background: linear-gradient(135deg, #059669 0%, #0284c7 100%) !important;
            color: #ffffff !important;
            box-shadow: 0 4px 15px rgba(2, 132, 199, 0.45) !important;
            transition: all 0.2s ease-in-out !important;
          }
          .btn-run-vibrant:hover {
            box-shadow: 0 6px 20px rgba(0, 240, 255, 0.6) !important;
            transform: translateY(-1px);
          }

          /* Dropdown Menu Popup - Crisp Vibrant High Contrast, Never Obstructed */
          .custom-select-menu, .q-menu, body > .q-menu, .q-portal .q-menu, .q-menu.q-position-engine {
            background-color: #0b1730 !important;
            background: #0b1730 !important;
            color: #ffffff !important;
            border: 2px solid #00f0ff !important;
            border-radius: 10px !important;
            box-shadow: 0 14px 40px rgba(0, 0, 0, 0.95), 0 0 20px rgba(0, 240, 255, 0.35) !important;
            max-height: 380px !important;
            z-index: 99999 !important;
            padding: 6px 0 !important;
          }
          .custom-select-menu .q-item, .q-menu .q-item, body > .q-menu .q-item, .q-portal .q-menu .q-item {
            color: #ffffff !important;
            min-height: 38px !important;
            font-size: 14px !important;
            font-weight: 600 !important;
            padding: 8px 18px !important;
            transition: all 0.15s ease;
          }
          .custom-select-menu .q-item:hover, 
          .custom-select-menu .q-item.q-manual-focusable--focused,
          .q-menu .q-item:hover, 
          .q-menu .q-item.q-manual-focusable--focused {
            background-color: rgba(0, 240, 255, 0.25) !important;
            color: #00f0ff !important;
            padding-left: 24px !important;
          }
          .custom-select-menu .q-item--active, 
          .q-menu .q-item--active {
            background-color: #0284c7 !important;
            color: #ffffff !important;
            font-weight: 700 !important;
          }
          .custom-select-menu .q-item__label, 
          .q-menu .q-item__label {
            color: inherit !important;
          }

          /* Input Field Styling */
          .q-field--outlined .q-field__control {
            background-color: #071022 !important;
            border-color: rgba(56, 189, 248, 0.35) !important;
            border-radius: 8px !important;
          }
          .q-field--outlined .q-field__control:hover {
            border-color: #38bdf8 !important;
            box-shadow: 0 0 8px rgba(56, 189, 248, 0.3) !important;
          }
          .q-field--outlined.q-field--focused .q-field__control {
            border-color: #00f0ff !important;
            box-shadow: 0 0 12px rgba(0, 240, 255, 0.35) !important;
          }
          .q-field__native, .q-field__input {
            color: #ffffff !important;
          }
          .q-field__label {
            color: #38bdf8 !important;
          }

          /* Simulation Speed Toggle Button Group */
          .sim-speed-btn-group {
            background-color: #070f20 !important;
            border: 1px solid rgba(56, 189, 248, 0.35) !important;
            border-radius: 8px !important;
          }
          .sim-speed-btn-group .q-btn {
            font-size: 12.5px !important;
            font-weight: 700 !important;
            transition: all 0.2s ease !important;
          }

          /* Plotly Modebar Styling */
          .js-plotly-plot .plotly .modebar {
            background: transparent !important;
          }
          /* Custom scrollbars */
          ::-webkit-scrollbar {
            width: 8px;
            height: 8px;
          }
          ::-webkit-scrollbar-track {
            background: #080e1b;
          }
          ::-webkit-scrollbar-thumb {
            background: #1e293b;
            border-radius: 4px;
          }
          ::-webkit-scrollbar-thumb:hover {
            background: #0284c7;
          }
        </style>
        <script>
        // Immediately enforce Dark Mode on script evaluation and DOM ready
        if (window.Quasar) {
            Quasar.Dark.set(true);
        }
        document.addEventListener('DOMContentLoaded', () => {
            if (window.Quasar) {
                Quasar.Dark.set(true);
            }
            if (window.matchMedia) {
                const mq = window.matchMedia('(prefers-color-scheme: dark)');
                mq.addEventListener('change', e => {
                    if (window.theme_mode === 'system') {
                        if (window.Quasar) Quasar.Dark.set('auto');
                    }
                });
            }
            // Dynamic speed-aware animation frame advancement loop
            function runAnimLoop() {
                try {
                    const vm = (window.Stipple && window.Stipple.vm) || (window.__stipple && window.__stipple.vm);
                    if (vm && vm.anim_playing && vm.anim_total_frames > 1) {
                        let cur = Number(vm.anim_frame) || 1;
                        let tot = Number(vm.anim_total_frames) || 1;
                        vm.anim_frame = cur >= tot ? 1 : cur + 1;
                    }
                } catch (e) {}
                const vm = (window.Stipple && window.Stipple.vm) || (window.__stipple && window.__stipple.vm);
                const speed = (vm && Number(vm.sim_speed)) || 1.0;
                const delay = Math.max(15, Math.round(85 / speed));
                setTimeout(runAnimLoop, delay);
            }
            runAnimLoop();
        });
        </script>
        """
    ],
    core_theme = true
)

# Register root route with enhanced layout
@page("/", ui, layout = APP_LAYOUT)

# Health endpoint for deployment checks
route("/health") do
    "OK"
end

# Check if a TCP port is free for binding
function is_port_free(host::String, port::Int)::Bool
    try
        s = Sockets.listen(parse(Sockets.IPAddr, host), port)
        close(s)
        return true
    catch
        return false
    end
end

# Start server functions
function run_app(; host="127.0.0.1", port=8000, async=false)
    Genie.config.run_as_server = true
    Genie.config.server_port = port
    Genie.config.server_host = host
    
    @init
    
    up(port, host; async=async)
end

function launch_app(; host="127.0.0.1", port=8000, open_browser=true)
    target_port = port
    if !is_port_free(host, target_port)
        @warn "Port $(target_port) is already in use by another process."
        while !is_port_free(host, target_port) && target_port < port + 20
            target_port += 1
        end
        if !is_port_free(host, target_port)
            @error "Could not find an available port in range $(port) to $(port + 20)."
            return nothing
        end
        @info "Automatically selected available port $(target_port)."
    end
    
    println("=" ^ 65)
    println("  Physics Modelling Lab")
    println("  Concept & Design by K.S.Chandra 2026")
    println("  Interactive Scientific Simulation Laboratory in Julia & Genie")
    println("=" ^ 65)
    println()
    println("  Web Server:  http://$(host):$(target_port)")
    println("  Healthcheck: http://$(host):$(target_port)/health")
    println("  Status:      Server is running. Press Ctrl+C to stop.")
    println("=" ^ 65)
    println()
    
    server = run_app(host=host, port=target_port, async=true)
    
    # Wait for listener to establish
    sleep(1.0)
    if server === nothing || server.webserver === nothing || !isopen(server.webserver)
        @error "Server failed to bind to $(host):$(target_port). Check system permissions or port status."
        return server
    end
    
    if open_browser
        try
            url = "http://$(host):$(target_port)"
            @static if Sys.iswindows()
                run(`cmd /c start $(url)`)
            elseif Sys.isapple()
                run(`open $(url)`)
            elseif Sys.islinux()
                run(`xdg-open $(url)`)
            end
            println("  [Browser] Successfully opened $(url)")
        catch err
            @warn "Could not launch default browser automatically: $err"
            println("  Please navigate to http://$(host):$(target_port) in your web browser.")
        end
    end
    
    # Robust keep-alive loop for non-interactive execution
    try
        while true
            sleep(1.0)
        end
    catch e
        if e isa InterruptException
            println("\n[Info] Shutting down Physics Modelling Lab server...")
            Genie.Server.down!()
            println("[Info] Server stopped successfully.")
        else
            rethrow(e)
        end
    end
    
    server
end
