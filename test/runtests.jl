# Run with: julia --project=. test/runtests.jl
using Test, LMStructures
include("load_functions.jl")
load_functions(joinpath(@__DIR__, "..", "main.jl"))
const sigma_tensile, sigma_compressive = 900e6, 100e6      # read as globals by getfailuremodes

@testset "Bolted_Joint_Analysis" begin
    t, L, W, d, hole, Em, Eb, al = 0.01, 0.0256, 0.0768, 0.0048, 0.0066, 3.8e9, 200e9, 0.001651
    Am, Ab = L * W - pi / 4 * hole^2, pi / 4 * d^2
    kb, km = Eb * Ab / (t + 2al), Em * Am / t
    phi = kb / (kb + km)                                    # share of an outside load taken by the bolt
    P = 2000.0
    sep, crush, brk = getfailuremodes(P, t, L, W, d, hole, Em, Eb, 0.002, 0, al)
    @test sep ≈ P / (1 - phi)                               # joint opens
    @test brk ≈ sigma_tensile * Ab                          # stronger than at separation: the bolt breaks alone
    @test crush ≈ -(sigma_compressive * Am)                 # bolt slack first, so the parts carry it all
    # no preload: the joint opens at once; a preload above the bolt's strength leaves no capacity
    @test getfailuremodes(0.0, t, L, W, d, hole, Em, Eb, 0.002, 0, al)[1] == 0
    @test getfailuremodes(2sigma_tensile * Ab, t, L, W, d, hole, Em, Eb, 0.002, 0, al) == (0.0, -0.0, 0.0)
end
