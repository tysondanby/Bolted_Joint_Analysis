# Loads the definitions of a script without running the script: imports, functions and types only.
function load_functions(path; skip = (:Plots,))
    defines(ex) = ex isa Expr && (ex.head in (:function, :struct, :abstract) ||
        (ex.head == :(=) && ex.args[1] isa Expr && ex.args[1].head == :call) ||
        (ex.head == :macrocall && any(defines, ex.args)))
    imports(ex) = ex isa Expr && ex.head in (:using, :import) &&
        !any(s -> occursin(string(s), string(ex)), skip)
    for ex in Meta.parseall(read(path, String); filename = path).args
        (imports(ex) || defines(ex)) && Core.eval(Main, ex)
    end
end
