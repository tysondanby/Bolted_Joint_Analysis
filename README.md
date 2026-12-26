# Bolted_Joint_Analysis

Preload and core thickness of a bolted sandwich joint, worst case over the
preload scatter.

> **Corrected result.** Earlier versions recommended about 14 kN preload for
> 16.2 kN capacity. That used the whole plate to resist crushing and the shank
> area of the bolt: the washer face would have crushed the core. Do not use the
> old result.

    julia --project -e 'using Pkg; Pkg.instantiate()'
    julia --project main.jl               # uses inputs.toml; prints the sheet
    julia --project plot.jl               # heat maps, joint.png

Tests: `julia --project test/runtests.jl`.
