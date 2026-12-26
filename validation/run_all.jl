# julia --project=. validation/run_all.jl
using Plots, LMStructures
include(joinpath(@__DIR__, "..", "main.jl"))
p0 = merge(read_inputs(joinpath(@__DIR__, "..", "inputs.toml")), (bolt_load_factors = [1.0], bolt_preload_scatter = 0.0))
core = 0.01
k = stiffnesses(p0, core)
phi = k.bolt / (k.bolt + k.member)
P = range(0, 0.99 * p0.stack_core_strength_Pa * washer_area(p0); length = 200)
model = [capacity(p0, x, core).separation for x in P]
closed = P ./ (1 - phi)
println("bolt share of the outside load: ", round(phi; sigdigits = 3))
println("largest relative difference in separation load: ", maximum(abs.(model[2:end] ./ closed[2:end] .- 1)))
mkpath(joinpath(@__DIR__, "figures"))
p = plot(P ./ 1000, closed ./ 1000; label = "preload / (1 - bolt share)", xlabel = "preload [kN]",
         ylabel = "separation load [kN]")
scatter!(p, P[1:10:end] ./ 1000, model[1:10:end] ./ 1000; label = "this script")
savefig(p, joinpath(@__DIR__, "figures", "separation.png"))
maximum(abs.(model[2:end] ./ closed[2:end] .- 1)) <= 1e-9 || error("FAILED: separation load differs from the closed form")
