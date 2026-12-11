include "mlir/Pass/PassBase.td"

def BFOptimize : Pass<"bf-optimize"> {
    let summary = "Optimize bf operations";
    let description = "Optimize bf operations";
}
