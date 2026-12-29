"""
ResultsPanel.jl - Results and analysis display panel
"""
module ResultsPanel

using GenieFramework
import Genie.Renderer.Html: div, span, label, p, h6

function results_panel_ui()
    card(var":class" = "dark_mode ? 'app-card-dark shadow-1 fit' : 'app-card-light shadow-1 fit'", [
        card_section([
            div(class = "text-h6 text-weight-bold text-primary q-mb-md", "Results & Analysis"),
            
            # Key Metrics Table
            div(v__if = "results_metadata && results_metadata.length > 0", [
                div(var":class" = "dark_mode ? 'text-subtitle2 text-weight-bold text-grey-3 q-mb-xs' : 'text-subtitle2 text-weight-bold text-grey-8 q-mb-xs'", "Calculated Quantities"),
                quasar(:list,
                    dense = true,
                    separator = true,
                    var":class" = "dark_mode ? 'rounded-borders bg-grey-10 text-white q-mb-md' : 'rounded-borders bg-grey-1 q-mb-md'",
                    [
                        quasar(:item, v__for = "(m, idx) in results_metadata", [
                            quasar(:item__section, var":class" = "dark_mode ? 'text-weight-medium text-grey-3' : 'text-weight-medium text-grey-8'", "{{ m.label }}"),
                            quasar(:item__section, side = true, var":class" = "dark_mode ? 'text-weight-bold text-light-blue-3' : 'text-weight-bold text-primary'", "{{ m.value }}")
                        ])
                    ]
                )
            ]),
            
            # Formatted Text / Details
            div(var":class" = "dark_mode ? 'text-subtitle2 text-weight-bold text-grey-3 q-mb-xs' : 'text-subtitle2 text-weight-bold text-grey-8 q-mb-xs'", "Log & Output"),
            div(var":class" = "dark_mode ? 'q-pa-sm bg-grey-10 text-grey-2 rounded-borders text-body2 q-mb-md' : 'q-pa-sm bg-grey-1 text-grey-9 rounded-borders text-body2 q-mb-md'",
                style = "white-space: pre-wrap; font-family: monospace; font-size: 13px; max-height: 240px; overflow-y: auto; border: 1px solid rgba(128,128,128,0.2);",
                "{{ results_text }}"
            ),
            
            # Export results button
            quasar(:btn,
                label = "Export Results to JSON",
                icon = "download",
                color = "secondary",
                unelevated = true,
                class = "full-width q-mt-sm",
                @click("export_results_btn = true"),
                var":disable" = "!plot_traces || plot_traces.length === 0"
            )
        ])
    ])
end

export results_panel_ui

end # module
