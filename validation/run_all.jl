# julia --project=. validation/run_all.jl
using Plots, LMStructures
include(joinpath(@__DIR__, "..", "test", "load_functions.jl"))
load_functions(joinpath(@__DIR__, "..", "main.jl"))
const sigma_tensile, sigma_compressive = 900e6, 100e6
t, L, W, d, hole, Em, Eb, al = 0.01, 0.0256, 0.0768, 0.0048, 0.0066, 3.8e9, 200e9, 0.001651
Am, Ab = L * W - pi / 4 * hole^2, pi / 4 * d^2
phi = (Eb * Ab / (t + 2al)) / (Eb * Ab / (t + 2al) + Em * Am / t)
P = range(0, 0.99 * sigma_tensile * Ab; length = 200)
model = [getfailuremodes(p, t, L, W, d, hole, Em, Eb, 0.002, 0, al)[1] for p in P]
closed = P ./ (1 - phi)
println("bolt share of the outside load: ", round(phi; sigdigits = 3))
println("largest relative difference in separation load: ", maximum(abs.(model[2:end] ./ closed[2:end] .- 1)))
mkpath(joinpath(@__DIR__, "figures"))
p = plot(P ./ 1000, closed ./ 1000; label = "preload / (1 - bolt share)", xlabel = "preload [kN]",
         ylabel = "separation load [kN]")
scatter!(p, P[1:10:end] ./ 1000, model[1:10:end] ./ 1000; label = "this script")
savefig(p, joinpath(@__DIR__, "figures", "separation.png"))
