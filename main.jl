A_m = 10
E_m = 10E6
A_b = .1
E_b = 200E6
L_b = 0.1
L_m = 0.08
Preload = 10000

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


function getfailuremodes(Preload,sandwichthickness,sandwichlength,sandwichwidth,boltdiameter,holediameter,E_m,E_b,washerthickness,nwashers,aluminumthickness)
    A_m = sandwichlength*sandwichwidth - (pi/4)*holediameter^2
    A_b = (pi/4)*boltdiameter^2
    L_m = sandwichthickness
    L_b = sandwichthickness + 2*aluminumthickness + nwashers*washerthickness
    delta_mp = Preload*L_m/(A_m*E_m)
    delta_bp = Preload*L_b/(A_b*E_b)

    #applied force for joint separation
    separation_force = A_b*E_b*(delta_bp + delta_mp)/L_b

    #applied force for sandwich failure
    delta_squash = delta_mp - sigma_compressive*L_m/E_m
    squash_force = A_b*E_b*delta_bp/L_b - A_m*E_m*delta_mp/L_m + delta_squash*(A_b*E_b/L_b + A_m*E_m/L_m)

    #applied force for bolt failure
    delta_bolt = sigma_tensile*L_b/E_b - delta_bp
    bolt_break_force = A_b*E_b*delta_bp/L_b - A_m*E_m*delta_mp/L_m + delta_bolt*(A_b*E_b/L_b + A_m*E_m/L_m)
    return separation_force, squash_force, bolt_break_force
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
maximum_critical_force = 0.0
minimum_critical_force = 0.0
maxi = 0
maxj = 0
mini = 0
minj = 0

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

#bestpreload = preloads[maxi]
#bestthickness = thicknesses[maxj]
println()
#println("Preload: $bestpreload")
#println("Thickness: $bestthickness")
println("Critical load: $maximum_critical_force N")
p = plot_side_by_side_heatmaps(thicknesses*1000,preloads ./ 1000,0.001*critical_forces_high,-0.001*critical_forces_low; title0 = "Tensile Strength (kN)", title1 = "Compressive Strength (kN)", xlabel = "Sandwich Thickness (mm)", ylabel = "Bolt Pretension (kN)")