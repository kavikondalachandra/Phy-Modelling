"""
SimulationController.jl - Controls simulation execution and animation
"""
module SimulationController

using GenieFramework
import Genie.Renderer.Html: div, span, label, p, h6

function simulation_controller_ui()
    card(var":class" = "dark_mode ? 'app-card-dark q-mb-sm shadow-1' : 'app-card-light q-mb-sm shadow-1'", [
        card_section([
            div(var":class" = "dark_mode ? 'text-subtitle1 text-weight-bolder text-cyan-4 q-mb-sm' : 'text-subtitle1 text-weight-bolder text-primary q-mb-sm'", "Simulation Control"),
            
            # Action Buttons
            div(class = "row q-gutter-x-sm q-mb-sm", [
                div(class = "col", [
                    quasar(:btn,
                        label = "Run Simulation",
                        icon = "play_arrow",
                        unelevated = true,
                        class = "full-width text-weight-bolder btn-run-vibrant",
                        @click("run_sim_btn = true"),
                        var":loading" = "running",
                        var":disable" = "running"
                    )
                ]),
                div(class = "col-auto", [
                    quasar(:btn,
                        icon = "stop",
                        color = "negative",
                        flat = true,
                        round = true,
                        @click("stop_sim_btn = true"),
                        var":disable" = "!running",
                        tooltip = "Stop simulation"
                    )
                ])
            ]),
            
            # Progress indicator
            div(v__if = "running", class = "q-my-sm", [
                quasar(:linear__progress,
                    indeterminate = true,
                    color = "cyan",
                    rounded = true,
                    size = "6px"
                )
            ]),
            
            # Status line
            div(var":class" = "dark_mode ? 'text-caption text-grey-2 q-mb-sm' : 'text-caption text-grey-8 q-mb-sm'", [
                quasar(:icon, name = "info", class = "q-mr-xs text-cyan-4"),
                span("{{ simulation_status }}")
            ]),

            # Simulation Speed Control Buttons
            div(class = "q-mb-md q-pa-sm rounded-borders", style = "background: rgba(6, 182, 212, 0.12); border: 1px solid rgba(6, 182, 212, 0.35);", [
                div(class = "row items-center justify-between q-mb-xs q-px-xs", [
                    div(class = "row items-center", [
                        quasar(:icon, name = "speed", size = "18px", class = "q-mr-xs text-cyan-4"),
                        span("Simulation Speed", class = "text-caption text-weight-bold text-cyan-2")
                    ]),
                    quasar(:badge, color = "cyan-9", text__color = "cyan-2", class = "text-weight-bolder q-px-sm", "{{ sim_speed }}x")
                ]),
                quasar(:btn__toggle,
                    v__model = "sim_speed",
                    dense = true,
                    rounded = true,
                    spread = true,
                    unelevated = true,
                    class = "full-width sim-speed-btn-group q-mt-xs",
                    color = "blue-grey-10",
                    toggle__color = "cyan-5",
                    text__color = "grey-3",
                    toggle__text__color = "dark",
                    var":options" = "[
                        {label: '0.5x', value: 0.5},
                        {label: '1.0x', value: 1.0},
                        {label: '2.0x', value: 2.0},
                        {label: '4.0x', value: 4.0}
                    ]"
                )
            ]),
            
            # Animation Controls (only visible when model has animation frames)
            div(v__if = "anim_total_frames > 0", var":class" = "dark_mode ? 'q-mt-sm q-pa-sm bg-grey-10 rounded-borders' : 'q-mt-sm q-pa-sm bg-grey-1 rounded-borders'", [
                div(class = "row items-center justify-between q-mb-xs", [
                    div(class = "text-caption text-weight-bold text-cyan-3", "Time Evolution Animation"),
                    span("Rate: {{ sim_speed }}x", class = "text-caption text-amber-4 text-weight-bold")
                ]),
                
                div(class = "row items-center justify-around q-my-xs", [
                    # Previous Frame
                    quasar(:btn,
                        icon = "skip_previous",
                        round = true,
                        flat = true,
                        dense = true,
                        size = "sm",
                        color = "cyan-4",
                        @click("anim_prev_btn = true"),
                        var":disable" = "anim_frame <= 1"
                    ),
                    # Play / Pause
                    quasar(:btn,
                        var":icon" = "anim_playing ? 'pause' : 'play_arrow'",
                        round = true,
                        color = "cyan-6",
                        dense = true,
                        size = "md",
                        class = "shadow-2",
                        @click("anim_play_btn = true")
                    ),
                    # Next Frame
                    quasar(:btn,
                        icon = "skip_next",
                        round = true,
                        flat = true,
                        dense = true,
                        size = "sm",
                        color = "cyan-4",
                        @click("anim_next_btn = true"),
                        var":disable" = "anim_frame >= anim_total_frames"
                    )
                ]),
                
                # Scrubber slider with debounce
                quasar(:slider,
                    v__model = "anim_frame",
                    var":min" = 1,
                    var":max" = "anim_total_frames",
                    var":step" = 1,
                    debounce = "80",
                    label = true,
                    dense = true,
                    color = "cyan-5",
                    var":dark" = "dark_mode",
                    class = "q-mt-xs"
                ),
                
                # Frame label
                div(var":class" = "dark_mode ? 'text-caption text-center text-cyan-2' : 'text-caption text-center text-grey-7'", "Frame {{ anim_frame }} / {{ anim_total_frames }}")
            ])
        ])
    ])
end

export simulation_controller_ui

end # module
