# Validation report: Bolted_Joint_Analysis

Tiers: 1 self-consistency, 2 empirical rules and formulas, 3 public test cases, 4 internal test cases (none yet).
Results below were run on 2026-12-25 on the `review-fixes` branch (LMStructures 0.3.0).

> **Corrected result.** The earlier headline (16.2 kN capacity at 14.1 kN preload) is wrong: it credited the whole plate
> against crushing and the shank area for bolt strength. The washer face crushes above about 3.7 kN preload. Worst case over
> +/-25 % preload and load entry 0.5 to 1.0: **2.65 kN nominal preload, 4.75 mm core, 3.37 kN capacity** against 3.04 kN
> required, a margin of only 1.11 on inputs that have no source.

## Summary

| Model | Tier | Main evidence | Error against tolerance | Blocks the next tier |
|---|---|---|---|---|
| Joint capacities (`capacity`, LMStructures `bolted_joint`) | 2 | closed form, preload / (1 - bolt share) | round-off | Published load tests of a bolted sandwich panel |
| Cone stiffness of the clamped stack (LMStructures `frustum_stiffness`) | 1 | far below the full-area value | not assessed | Measured joint stiffness |
| Bolt and washer-face strength | 1 | thread and annulus areas | not assessed | Sourced or measured strengths |

## Uncertainty of the errors above

"Not known" means no source gives it and it has not been estimated.

| Check | Data (reference) | Input | Numerical |
|---|---|---|---|
| Separation load against closed form | none: analytical reference | does not enter: both use the same inputs | round-off (2e-16) |
| Cone stiffness, strengths, capacities | no reference | not known: preload scatter of 25 % is assumed and applied as a worst case | preload and core sweeps are stepped; step error not assessed |

## How to run

    julia --project=. test/runtests.jl          # tier 1, about a minute
    julia --project=. validation/run_all.jl

## Preloaded joint (tier 2)

**What is tested.** The separation load against the classical two-spring joint result, over the preload range.

**Method.** The script's geometry with a 10 mm core, load entry 1.0, no preload scatter.

**Reference.** J. E. Shigley et al., *Mechanical Engineering Design*, chapter 8 (preloaded tension joints).

**Result.** The bolt takes 0.817 of an outside load; separation loads agree to round-off.

![Preloaded joint (tier 2)](validation/figures/separation.png)

**Tolerance.** Round-off: the same algebra in two forms, so this checks the wiring of the inputs, not the physics.

**Not covered.** The load-entry factor, bending, prying, shear, creep of the core, loss of preload.
