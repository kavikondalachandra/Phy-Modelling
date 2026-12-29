#!/usr/bin/env julia
# launch.jl - Direct launch script for Physics Modelling Application
# Concept & Design by K.S.Chandra 2026

using Pkg
Pkg.activate(@__DIR__)

include(joinpath(@__DIR__, "src", "PhysicsModelling.jl"))
using .PhysicsModelling

PhysicsModelling.launch_app(host="127.0.0.1", port=8000, open_browser=true)
