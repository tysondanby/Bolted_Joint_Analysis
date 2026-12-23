# Validation report: Bolted_Joint_Analysis

Tiers: 1 self-consistency, 2 empirical rules and formulas, 3 public test cases, 4 internal test cases (none yet).
Results below were run on code commit `1f2086b` on 2026-12-23.

## Summary

| Model | Tier | Main evidence | Error against tolerance | Blocks the next tier |
|---|---|---|---|---|
| Joint separation load (`getfailuremodes`, from LMStructures `bolted_joint`) | 2 | closed form, preload / (1 - bolt share) | 2e-16 relative | Published load tests of a bolted sandwich panel |
| Crush and bolt-break loads | 2 | hand calculation in the two cases where one part carries the whole load | exact | as above |
| Stiffness of bolt and sandwich (full area carries the clamp load) | 1 | none beyond the definition | not assessed | Cone-of-influence or measured stiffness |

**Limits that make the result optimistic** (stated in the script): the whole sandwich area is taken to carry the clamp
load, and bolt strength uses the full shank area, about 29 % more than the threaded area of a #10-32 bolt.

## How to run

    julia --project=. test/runtests.jl          # tier 1, seconds
    julia --project=. validation/run_all.jl

## Preloaded joint (tier 2)

**What is tested.** The separation load against the classical two-spring joint result, over the preload range.

**Method.** The script's geometry with a 10 mm sandwich.

**Reference.** J. E. Shigley et al., *Mechanical Engineering Design*, chapter 8 (preloaded tension joints).

**Result.** The bolt takes 0.270 of an outside load; separation loads agree to round-off.

![Preloaded joint (tier 2)](validation/figures/separation.png)

**Tolerance.** Round-off: the same algebra in two forms, so this checks the wiring of the inputs, not the physics.

**Not covered.** Bending, prying, shear, creep of the core, loss of preload.
