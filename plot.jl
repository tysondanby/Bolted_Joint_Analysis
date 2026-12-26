# Heat maps of the worst-case capacities: julia --project plot.jl [inputs.toml]
using Plots
include(joinpath(@__DIR__, "main.jl"))

path = isempty(ARGS) ? joinpath(@__DIR__, "inputs.toml") : ARGS[1]
r = solve(read_inputs(path))
map_of(field, title) = heatmap(1000 .* r.cores, r.preloads ./ 1000, getfield.(r.results, field) ./ 1000;
                               title, xlabel = "core thickness [mm]", ylabel = "nominal preload [kN]")
savefig(plot(map_of(:tension, "tension capacity [kN]"), map_of(:crush, "compression limit [kN]");
             size = (1000, 400)), "joint.png")
println("wrote joint.png\n", record_line(path))
