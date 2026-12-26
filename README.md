# Bolted_Joint_Analysis

**Question it answers:** what preload and core thickness a bolted sandwich joint needs to carry a tension load.

**Julia:** 1.11 or later (tested with 1.12.5). Once per computer (the core packages are private):

    gh auth login && gh auth setup-git
    export JULIA_PKG_USE_CLI_GIT=true
    julia -e 'using Pkg; Pkg.Registry.add("General"); Pkg.Registry.add(url="https://github.com/Lystrup-Maher/LMRegistry.git")'

**Start:**

    julia --project=. -e 'using Pkg; Pkg.instantiate()'
    julia --project=. main.jl

**Limits:** tension only, from one bolted joint geometry; bolt and core strengths, washer size and preload scatter are assumed; no bending, prying, shear, creep or load test.

**Use instead:** [LMStructures](https://github.com/Lystrup-Maher/LMStructures) (`bolted_joint`) for other joints; FreeCAD FEM for the stresses around one.

## Details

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

The sheet and `plot.jl` print a record line (commit, versions, input hash): keep it with any copy of a result.
