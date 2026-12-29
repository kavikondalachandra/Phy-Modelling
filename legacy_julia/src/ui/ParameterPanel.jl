"""
ParameterPanel.jl - Dynamic parameter inputs panel
"""
module ParameterPanel

using GenieFramework
import Genie.Renderer.Html: div, span, label, p, h6

function parameter_panel_ui()
    card(var":class" = "dark_mode ? 'app-card-dark q-mb-sm shadow-1' : 'app-card-light q-mb-sm shadow-1'", [
        card_section([
            div(class = "row items-center justify-between q-mb-sm", [
                div(var":class" = "dark_mode ? 'text-subtitle1 text-weight-bolder text-cyan-4' : 'text-subtitle1 text-weight-bolder text-primary'", "Parameters"),
                quasar(:btn,
                    label = "Reset Defaults",
                    icon = "restart_alt",
                    size = "sm",
                    flat = true,
                    color = "amber-5",
                    dense = true,
                    class = "text-weight-bold",
                    @click("reset_params_btn = true")
                )
            ]),
            div(v__for = "(p, idx) in param_items", class = "q-mb-md", [
                # Parameter Label & Unit
                div(var":class" = "dark_mode ? 'text-caption text-weight-medium text-grey-2 q-mb-xs' : 'text-caption text-weight-medium text-grey-9 q-mb-xs'", [
                    span("{{ p.description || p.name }} "),
                    span(v__if = "p.unit && p.unit !== '-'", var":class" = "dark_mode ? 'text-cyan-3 text-weight-regular' : 'text-primary text-weight-regular'", "({{ p.unit }})")
                ]),
                # Dropdown for categorical parameters
                div(v__if = "p.is_select", [
                    quasar(:select,
                        v__model = "p.value",
                        var":options" = "p.options",
                        dense = true,
                        outlined = true,
                        options__dense = true,
                        behavior = "menu",
                        popup__content__class = "custom-select-menu",
                        var":dark" = "dark_mode"
                    )
                ]),
                # Slider + Number input for continuous range parameters with debounce
                div(v__else__if = "p.is_num", class = "row items-center q-gutter-x-sm", [
                    div(class = "col", [
                        quasar(:slider,
                            var"v-model.number" = "p.value",
                            var":min" = "p.min",
                            var":max" = "p.max",
                            var":step" = "p.is_int ? 1 : p.step",
                            debounce = "100",
                            label = true,
                            dense = true,
                            color = "cyan-5",
                            var":dark" = "dark_mode"
                        )
                    ]),
                    div(class = "col-4", [
                        quasar(:input,
                            var"v-model.number" = "p.value",
                            type = "number",
                            debounce = "200",
                            var":step" = "p.is_int ? 1 : p.step",
                            dense = true,
                            outlined = true,
                            var":dark" = "dark_mode"
                        )
                    ])
                ]),
                # Fallback input for other parameters with debounce
                div(v__else = true, [
                    quasar(:input,
                        v__model = "p.value",
                        debounce = "200",
                        dense = true,
                        outlined = true,
                        var":dark" = "dark_mode"
                    )
                ])
            ])
        ])
    ])
end

export parameter_panel_ui

end # module
