using LMStructures, Plots

function plot_side_by_side_heatmaps(x, y, z0, z1; 
                                    title0="Matrix Z0", 
                                    title1="Matrix Z1", 
                                    cmap=:viridis, 
                                    xlabel="X Axis", 
                                    ylabel="Y Axis")
    
    # Create the first heatmap
    p1 = heatmap(x, y, z0, 
                 title=title0, 
                 color=cmap, 
                 xlabel=xlabel, 
                 ylabel=ylabel)
    
    # Create the second heatmap
    p2 = heatmap(x, y, z1, 
                 title=title1, 
                 color=cmap, 
                 xlabel=xlabel, 
                 ylabel=ylabel)
    
    # Combine into a side-by-side layout (1 row, 2 columns)
    # size=(width, height) in pixels
    plot(p1, p2, layout=(1, 2))#, size=(900, 400))
end


# Outside loads [N] that open the joint, crush the sandwich (negative: compression) and break the bolt.
# Two assumptions make this optimistic:
#  - The full sandwich area carries the clamping load. Around a small bolt it spreads only as a cone
#    (LMStructures.frustum_stiffness), so the real sandwich is softer and more highly loaded near the hole.
#  - Bolt strength uses the full shank area. Threads leave less (LMStructures.tensile_stress_area):
#    about 29 % less for a #10-32 bolt.
function getfailuremodes(Preload,sandwichthickness,sandwichlength,sandwichwidth,boltdiameter,holediameter,E_m,E_b,washerthickness,nwashers,aluminumthickness)
    A_m = sandwichlength*sandwichwidth - (pi/4)*holediameter^2
    A_b = (pi/4)*boltdiameter^2
    L_b = sandwichthickness + 2*aluminumthickness + nwashers*washerthickness
    j = bolted_joint(preload = Preload, bolt_stiffness = axial_stiffness(E_b, A_b, L_b),
                     member_stiffness = axial_stiffness(E_m, A_m, sandwichthickness),
                     bolt_strength = sigma_tensile*A_b, member_strength = sigma_compressive*A_m)
    return j.separation, -j.crush, j.bolt_break
end

sandwichlength = 0.0256
sandwichwidth = 0.0768
aluminumthickness = 0.001651
E_m = 3.8E9
E_b = 200E9
washerthickness = 0.002
nwashers = 0
boltdiameter = .1887*0.0254
holediameter = .26*0.0254
sigma_compressive = 100E6
sigma_tensile = 900E6

apply_limit_strength = true
minimum_required_tensile_strength = 3043.251

maxpreload = sigma_tensile*(pi/4)*boltdiameter^2 #Max preload is torque-to-yeild
preloads = collect(range(0,maxpreload,1000))#N
thicknesses = collect(0:0.00025:0.03)#m

separation_force = zeros((length(preloads),length(thicknesses)))
squash_force = similar(separation_force)
bolt_break_force = similar(separation_force)
critical_forces_high = similar(separation_force)
critical_forces_low = similar(separation_force)

for i = 1:1:length(preloads)
    for j = 1:1:length(thicknesses)
        separation_force[i,j], squash_force[i,j], bolt_break_force[i,j] = getfailuremodes(preloads[i],thicknesses[j],sandwichlength,sandwichwidth,boltdiameter,holediameter,E_m,E_b,washerthickness,nwashers,aluminumthickness)
        critical_forces_high[i,j] = minimum([separation_force[i,j], bolt_break_force[i,j]])
        critical_forces_low[i,j] = squash_force[i,j]

        #joint failure check
        if !(critical_forces_low[i,j] < 0.0) || !(critical_forces_high[i,j] > 0.0) || ((apply_limit_strength == true) && critical_forces_high[i,j] < minimum_required_tensile_strength)
            critical_forces_high[i,j] = 0.0
            critical_forces_low[i,j] = 0.0
        end
    end
end

maximum_critical_force, best = findmax(critical_forces_high)
println("Highest tensile strength: $(round(maximum_critical_force)) N at $(round(preloads[best[1]])) N preload and $(round(1000*thicknesses[best[2]], digits = 2)) mm thickness")
p = plot_side_by_side_heatmaps(thicknesses*1000,preloads ./ 1000,0.001*critical_forces_high,-0.001*critical_forces_low; title0 = "Tensile Strength (kN)", title1 = "Compressive Strength (kN)", xlabel = "Sandwich Thickness (mm)", ylabel = "Bolt Pretension (kN)")
