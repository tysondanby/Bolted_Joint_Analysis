# Preload and sandwich thickness of a bolted joint, worst case over the preload band.
using LMStructures
using TOML
using LMBase: run_record

const INPUT_KEYS = Dict(
    "requirement" => ("tension_N",),
    "bolt" => ("diameter_m", "pitch_m", "strength_Pa", "E_Pa", "preload_scatter", "load_factors"),
    "washer" => ("outer_diameter_m", "thickness_m", "extra_count"),
    "stack" => ("hole_diameter_m", "core_E_Pa", "core_strength_Pa", "plate_material", "plate_thickness_m"),
    "sweep" => ("thickness_min_m", "thickness_max_m", "thickness_step_m", "preload_points"))

"Read an input file into one NamedTuple keyed `section_key`; unknown or missing keys are errors."
function read_inputs(path)
    data = TOML.parsefile(path)
    for (section, table) in data
        haskey(INPUT_KEYS, section) || error("$path: unknown section [$section]")
        for key in keys(table)
            key in INPUT_KEYS[section] || error("$path: unknown key \"$key\" in [$section]")
        end
    end
    values = Pair{Symbol,Any}[]
    for (section, names) in INPUT_KEYS, key in names
        haskey(get(data, section, Dict()), key) || error("$path: missing \"$key\" in [$section]")
        push!(values, Symbol(section, "_", key) => data[section][key])
    end
    return (; values...)
end

thread_area(p) = tensile_stress_area(p.bolt_diameter_m, p.bolt_pitch_m; series = :unified)

washer_area(p) = pi / 4 * (p.washer_outer_diameter_m^2 - p.stack_hole_diameter_m^2)

"Bolt and clamped-stack stiffness [N/m] for a core thickness [m]. The load spreads as a 30 degree cone."
function stiffnesses(p, core)
    al = p.stack_plate_thickness_m
    E_plate = material(p.stack_plate_material; warn = false).model.E
    length = core + 2al + p.washer_extra_count * p.washer_thickness_m
    bolt = axial_stiffness(p.bolt_E_Pa, thread_area(p), length)
    face = p.washer_outer_diameter_m
    plate = frustum_stiffness(E_plate, al, p.stack_hole_diameter_m, face)
    half = frustum_stiffness(p.stack_core_E_Pa, core / 2, p.stack_hole_diameter_m, face + 2al * tand(30))
    member = 1 / (2 / plate + 2 / half)      # symmetric about mid-thickness
    return (; bolt, member)
end

"Worst-case capacities [N] at a nominal preload [N] and core thickness [m]."
function capacity(p, preload, core)
    k = stiffnesses(p, core)
    s = p.bolt_preload_scatter
    cases = map(p.bolt_load_factors) do n
        bolted_joint(preload = (preload * (1 - s), preload * (1 + s)), bolt_stiffness = k.bolt,
                     member_stiffness = k.member, bolt_strength = p.bolt_strength_Pa * thread_area(p),
                     member_strength = p.stack_core_strength_Pa * washer_area(p), load_factor = n)
    end
    return (tension = minimum(c.tension for c in cases), separation = minimum(c.separation for c in cases),
            bolt_break = minimum(c.bolt_break for c in cases), crush = minimum(c.crush for c in cases))
end

"Sweep preload and thickness. `best` is `nothing` when no design meets the requirement."
function solve(p)
    top = min(p.bolt_strength_Pa * thread_area(p), p.stack_core_strength_Pa * washer_area(p)) /
          (1 + p.bolt_preload_scatter)
    preloads = range(0, top; length = Int(p.sweep_preload_points))
    cores = p.sweep_thickness_min_m:p.sweep_thickness_step_m:p.sweep_thickness_max_m
    results = [capacity(p, P, t) for P in preloads, t in cores]
    # Balance the two ways to fail: the smaller of the tension margin and the washer crushing margin at the
    # top of the preload band is made as large as possible (then the thinnest core)
    crush_margin(i) = p.stack_core_strength_Pa * washer_area(p) /
                      max(preloads[i[1]] * (1 + p.bolt_preload_scatter), eps())
    score(i) = (round(min(results[i].tension / p.requirement_tension_N, crush_margin(i)); digits = 3), -i[2])
    ok = filter(i -> results[i].tension >= p.requirement_tension_N, vec(CartesianIndices(results)))
    best = isempty(ok) ? nothing : begin
        i = ok[argmax(map(score, ok))]
        (preload = preloads[i[1]], thickness = cores[i[2]], results[i]...)
    end
    return (; best, preloads, cores, results,
            strongest = maximum(r.tension for r in results))
end

"One-page sheet: inputs, assumptions, result and validation tier."
function sheet(io, p, source)
    r = solve(p)
    println(io, "Bolted sandwich joint (inputs: $source)\n\nInputs")
    for (name, value) in pairs(p)
        println(io, "  ", rpad(name, 28), value)
    end
    println(io, """

    Assumptions
      Bolt strength, core modulus and crushing strength have no source.
      Washer diameter and preload scatter are assumed, not measured.
      The washer face carries the crushing load (no spreading through the face plate is credited).
      No bending, prying, shear, creep or loss of preload.

    Sources
      LMStructures tensile_stress_area, frustum_stiffness (Shigley eq. 8-19) and bolted_joint.

    Result (worst case over the preload band and load factors)""")
    if r.best === nothing
        println(io, "  NO DESIGN MEETS THE REQUIREMENT of $(round(Int, p.requirement_tension_N)) N ",
                "(strongest: $(round(Int, r.strongest)) N)")
    else
        b = r.best
        println(io, "  nominal preload    $(round(Int, b.preload)) N +/- $(round(Int, 100 * p.bolt_preload_scatter)) %")
        println(io, "  core thickness     $(round(1000 * b.thickness; digits = 2)) mm")
        println(io, "  tension capacity   $(round(Int, b.tension)) N (required $(round(Int, p.requirement_tension_N)) N)")
        println(io, "  opens at           $(round(Int, b.separation)) N")
        hi = b.preload * (1 + p.bolt_preload_scatter)
        println(io, "  washer crushing    $(round(p.stack_core_strength_Pa * washer_area(p) / hi; digits = 2)) ",
                "times the top of the preload band")
        println(io, "  compression limit  $(round(Int, b.crush)) N of outside load on the joint, after preload")
        println(io, "  load entry assumed as ", join(p.bolt_load_factors, " and "), " of the stack; ",
                "a lower factor lowers the opening load")
    end
    println(io, "\nValidation: tier 2 for the joint algebra only; stiffness and strength inputs are tier 1. " *
                "No load test. See VALIDATIONS.md.")
    return r
end

"One line saying what produced a result, to keep with a saved copy of the sheet."
function record_line(path)
    r = run_record(tool = "Bolted_Joint_Analysis", files = [path], tool_dir = @__DIR__)
    return string("Record ", r["id"], ": commit ", first(get(r, "commit", "unknown"), 12),
                  get(r, "dirty", false) ? " (modified)" : "", ", LMStructures ", r["packages"]["LMStructures"]["version"],
                  ", Julia ", r["julia"], ", ", r["date"], ", input sha256 ", first(only(values(r["files"])), 12))
end

if abspath(PROGRAM_FILE) == @__FILE__
    path = isempty(ARGS) ? joinpath(@__DIR__, "inputs.toml") : ARGS[1]
    sheet(stdout, read_inputs(path), path)
    println(record_line(path))
end
