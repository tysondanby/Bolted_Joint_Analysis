# Run with: julia --project test/runtests.jl
using Test
include(joinpath(@__DIR__, "..", "main.jl"))

@testset "Bolted_Joint_Analysis" begin
    p = read_inputs(joinpath(@__DIR__, "..", "inputs.toml"))
    At, Aw = thread_area(p), washer_area(p)
    @test At ≈ pi / 4 * (p.bolt_diameter_m - 0.9743 * p.bolt_pitch_m)^2   # thread, not shank
    @test At < 0.75pi / 4 * p.bolt_diameter_m^2
    @test Aw ≈ 36.63e-6 atol = 0.01e-6                                     # washer face, not the plate

    # cone stiffness is far below the full-plate area the old code used
    k = stiffnesses(p, 0.01)
    @test k.member < p.stack_core_E_Pa * 0.0256 * 0.0768 / 0.01 / 3

    # worst case of the band: closed form at full load entry
    q = merge(p, (bolt_load_factors = [1.0],))
    share = k.bolt / (k.bolt + k.member)
    c = capacity(q, 1000.0, 0.01)
    @test c.separation ≈ 750 / (1 - share)
    @test c.bolt_break ≤ p.bolt_strength_Pa * At
    # a preload whose upper bound crushes the washer face leaves no capacity
    @test capacity(p, 1.01 * p.stack_core_strength_Pa * Aw / 1.25, 0.01).tension == 0

    r = solve(p)
    @test r.best.tension ≥ p.requirement_tension_N
    @test 1.25 * r.best.preload ≤ p.stack_core_strength_Pa * Aw
    # balanced design: tension margin and washer crushing margin agree
    @test r.best.tension / p.requirement_tension_N ≈ p.stack_core_strength_Pa * Aw / (1.25 * r.best.preload) rtol = 0.02
    @test r.best.thickness ≈ 0.00475
    @test r.best.preload ≈ 2647 atol = 2
    @test r.best.tension ≈ 3368 atol = 2
    # load entering only at head and nut (the old assumption) would allow far more
    @test solve(merge(p, (bolt_load_factors = [1.0],))).strongest > 10_000

    # the shipped example and plot script run, and say what produced them
    out = mktempdir() do dir
        cd(dir) do
            text = read(addenv(`$(Base.julia_cmd()) --project=$(dirname(@__DIR__))
                               $(joinpath(@__DIR__, "..", "plot.jl"))`, "GKSwstype" => "100"), String)
            @test isfile("joint.png")
            text
        end
    end
    @test occursin(r"Record \w+: commit \w+.*LMStructures \d", out)

    none = merge(p, (requirement_tension_N = 20000.0,))
    @test solve(none).best === nothing
    @test occursin("NO DESIGN MEETS THE REQUIREMENT", sprint(sheet, none, "test"))

    # every declared input changes some output (washer thickness needs a washer to act)
    probe = merge(p, (washer_extra_count = 1, sweep_preload_points = 40, sweep_thickness_step_m = 0.001))
    out(x) = (capacity(x, 2000.0, 0.01), capacity(x, 2800.0, 0.01), solve(x).best)
    base = out(probe)
    for key in keys(p)
        key === :requirement_tension_N && continue        # tested above
        v = probe[key]
        new = key === :stack_plate_material ? "Stainless steel 304" :
              key === :bolt_load_factors ? [1.0] :
              key === :sweep_preload_points ? 41 :
              key === :washer_extra_count ? 3 :
              key === :sweep_thickness_min_m ? 0.0055 :
              key === :sweep_thickness_max_m ? 0.004 : 1.1v
        @test out(merge(probe, NamedTuple{(key,)}((new,)))) != base
    end
end
