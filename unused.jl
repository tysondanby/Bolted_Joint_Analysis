abstract type BoltedJoint end
abstract type Bolt end
abstract type Washer end
abstract type Nut end

struct SimpleBoltedJoint <: BoltedJoint
    bolt<:Bolt
    topwasher<:Washer
    stack<:MaterialStack
    bottomwasher<:Washer
    nut<:Nut
end

struct SimpleBolt <: Bolt
    headdiameter
    length
    mass
    ID
    OD
    pitch
end

struct SimpleWasher <: Washer
    diameter
    thickness
    mass
end

struct SimpleNut <: Nut
    headdiameter
    mass
end

function getstiffness(joint<:BoltedJoint, preload; cone_angle = 30.0)
    #eachstiffness = zeros(length(getstack(joint))+2)
    return 0.0
end