"""
PlotPanel.jl - Plotting panel for simulation results
"""
module PlotPanel

using GenieFramework, StipplePlotly
import Genie.Renderer.Html: div, span, label, p, h6

function plot_panel_ui()
    card(var":class" = "dark_mode ? 'app-card-dark shadow-2 fit' : 'app-card-light shadow-2 fit'", [
        card_section(class = "q-pb-sm", [
            div(class = "row items-center justify-between q-col-gutter-sm", [
                div(class = "row items-center q-gutter-x-sm", [
                    div(class = "text-h6 text-weight-bold text-primary", "Simulation Visualization"),
                    quasar(:badge, v__if = "is_3d_plot", color = "deep-purple", class = "text-weight-bold", "3D Interactive"),
                    quasar(:badge, v__else = true, color = "primary", class = "text-weight-bold", "2D Graph")
                ]),
                div(class = "col-auto", style = "min-width: 260px;", [
                    quasar(:select,
                        v__model = "selected_plot_type",
                        var":options" = "plot_types",
                        dense = true,
                        outlined = true,
                        options__dense = true,
                        behavior = "menu",
                        popup__content__class = "custom-select-menu",
                        label = "Plot View",
                        color = "primary",
                        var":dark" = "dark_mode"
                    )
                ])
            ])
        ]),
        card_section([
            # Active Plot View
            div(v__if = "plot_traces && plot_traces.length > 0", class = "rounded-borders overflow-hidden shadow-1", [
                plot(:plot_traces,
                    layout = :plot_layout,
                    config = Dict("displayModeBar" => true, "responsive" => true),
                    style = "width: 100%; height: 560px;"
                )
            ]),
            # High-Contrast Vibrant Canvas Placeholder & Error Banner Canvas
            div(v__else = true, class = "row items-center justify-center rounded-borders q-pa-xl shadow-1",
                style = "height: 560px; background: linear-gradient(135deg, #070e1c 0%, #0d1e38 100%); color: #f8fafc; border: 1px solid rgba(56, 189, 248, 0.35);", [
                div(class = "text-center col-12 col-md-8", [
                    # If an error occurred during simulation
                    div(v__if = "simulation_status && simulation_status.indexOf('Error') !== -1", [
                        quasar(:icon, name = "warning", size = "64px", color = "negative", class = "q-mb-sm"),
                        div(class = "text-h6 text-weight-bold text-negative q-mb-xs", "Simulation Execution Error"),
                        div(class = "q-pa-md bg-dark rounded-borders text-body2 text-grey-4 q-mb-md text-left",
                            style = "font-family: monospace; font-size: 13px; max-height: 180px; overflow-y: auto; border: 1px solid #ef4444;",
                            "{{ simulation_status }}"
                        ),
                        quasar(:btn,
                            label = "Reset to Defaults & Re-Run",
                            icon = "restart_alt",
                            color = "primary",
                            unelevated = true,
                            class = "q-px-lg text-weight-bold",
                            @click("reset_params_btn = true")
                        )
                    ]),
                    # Standard Ready Canvas
                    div(v__else = true, [
                        quasar(:icon, name = "science", size = "72px", color = "cyan-4", class = "q-mb-sm"),
                        div(class = "text-h5 text-weight-bolder text-cyan-2 q-mb-xs", "Physics Simulation Canvas"),
                        div(class = "text-subtitle1 text-grey-4 q-mb-md",
                            "Model: {{ selected_model }} ({{ selected_plot_type }})"
                        ),
                        div(class = "text-body2 text-grey-5 q-mb-lg",
                            "Adjust equation parameters in the left panel, or click below to compute trajectory and visualize solution."
                        ),
                        quasar(:btn,
                            label = "Run Simulation",
                            icon = "play_arrow",
                            color = "primary",
                            size = "md",
                            unelevated = true,
                            class = "q-px-xl text-weight-bold",
                            @click("run_sim_btn = true"),
                            var":loading" = "running"
                        )
                    ])
                ])
            ])
        ])
    ])
end

export plot_panel_ui

end # module
