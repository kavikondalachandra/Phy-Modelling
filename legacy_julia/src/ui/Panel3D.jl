"""
Panel3D.jl - Dedicated 3D Interactive Simulation Visualization Panel
Concept & Design by K.S.Chandra 2026
"""
module Panel3D

using GenieFramework, StipplePlotly
import Genie.Renderer.Html: div, span, label, p, h6

function panel_3d_ui()
    card(var":class" = "dark_mode ? 'app-card-dark shadow-2 fit' : 'app-card-light shadow-2 fit'", [
        card_section(class = "q-pb-xs", [
            div(class = "row items-center justify-between q-col-gutter-sm", [
                # Title and Model Badges
                div(class = "row items-center q-gutter-x-sm", [
                    div(class = "text-h6 text-weight-bold text-primary", [
                        quasar(:icon, name = "view_in_ar", class = "q-mr-xs text-secondary"),
                        span("3D Simulation Panel")
                    ]),
                    quasar(:badge, color = "deep-purple", class = "text-weight-bold", "Interactive 3D"),
                    quasar(:badge, color = "teal", class = "text-weight-medium gt-xs", "{{ selected_model }}")
                ]),
                
                # 3D Camera & Display Controls Toolbar
                div(class = "row items-center q-gutter-x-sm", [
                    # Camera Preset Selector
                    div(class = "col-auto", [
                        label(var":class" = "dark_mode ? 'text-caption text-grey-4 q-mr-xs' : 'text-caption text-grey-7 q-mr-xs'", "View:"),
                        quasar(:btn__toggle,
                            v__model = "selected_3d_preset",
                            dense = true,
                            rounded = true,
                            unelevated = true,
                            var":outline" = true,
                            color = "primary",
                            toggle__color = "secondary",
                            var":options" = "[
                                {label: 'Iso', value: 'isometric', icon: 'view_in_ar'},
                                {label: 'Top', value: 'top', icon: 'north'},
                                {label: 'Front', value: 'front', icon: 'crop_square'},
                                {label: 'Side', value: 'side', icon: 'view_sidebar'}
                            ]"
                        )
                    ]),
                    
                    # Colorscale Selector
                    div(class = "col-auto gt-sm", style = "min-width: 140px;", [
                        quasar(:select,
                            v__model = "selected_3d_colorscale",
                            var":options" = "['Viridis', 'Plasma', 'Turbo', 'Electric', 'Hot', 'Jet']",
                            dense = true,
                            outlined = true,
                            options__dense = true,
                            behavior = "menu",
                            popup__content__class = "custom-select-menu",
                            label = "Palette",
                            color = "secondary",
                            var":dark" = "dark_mode"
                        )
                    ])
                ])
            ])
        ]),
        
        card_section([
            # Active 3D Plot View
            div(v__if = "plot_3d_traces && plot_3d_traces.length > 0", class = "rounded-borders overflow-hidden shadow-1", [
                plot(:plot_3d_traces,
                    layout = :plot_3d_layout,
                    config = Dict(
                        "displayModeBar" => true,
                        "responsive" => true,
                        "scrollZoom" => true,
                        "displaylogo" => false
                    ),
                    style = "width: 100%; height: 560px;"
                )
            ]),
            
            # High-Contrast Vibrant Canvas Placeholder
            div(v__else = true, class = "row items-center justify-center rounded-borders q-pa-xl shadow-1",
                style = "height: 560px; background: linear-gradient(135deg, #070e1c 0%, #0d1e38 100%); color: #f8fafc; border: 1px solid rgba(56, 189, 248, 0.35);", [
                div(class = "text-center col-12 col-md-8", [
                    quasar(:icon, name = "3d_rotation", size = "72px", color = "cyan-4", class = "q-mb-sm"),
                    div(class = "text-h5 text-weight-bolder text-cyan-2 q-mb-xs", "3D Interactive Simulation View"),
                    div(class = "text-subtitle1 text-grey-4 q-mb-md",
                        "Compute simulation to generate 3D spatial trajectory, phase-space, and surface mesh for {{ selected_model }}."
                    ),
                    quasar(:btn,
                        label = "Compute & Render 3D Model",
                        icon = "play_arrow",
                        color = "primary",
                        size = "md",
                        unelevated = true,
                        class = "q-px-xl text-weight-bold",
                        @click("run_sim_btn = true"),
                        var":loading" = "running"
                    )
                ])
            ]),
            
            # 3D Navigation Guide Footer
            div(class = "row items-center justify-between q-mt-xs q-px-sm text-caption text-grey-6", [
                div([
                    quasar(:icon, name = "touch_app", size = "xs", class = "q-mr-xs text-primary"),
                    span("Rotate: Left-Click + Drag | Pan: Right-Click + Drag | Zoom: Scroll Wheel | Reset: Double Click")
                ]),
                div(class = "gt-xs", [
                    span("Concept & Design by K.S.Chandra 2026")
                ])
            ])
        ])
    ])
end

export panel_3d_ui

end # module
