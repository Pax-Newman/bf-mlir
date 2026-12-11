
#include "BF/BFPasses.h"
#include "mlir/IR/BuiltinOps.h"

namespace mlir::bf {

#define GEN_PASS_DEF_BFOPTIMIZE
#include "BF/BFPasses.h.inc"

struct BFOptimize : public impl::BFOptimizeBase<BFOptimize> {
    void runOnOperation() override {}

    using impl::BFOptimizeBase<BFOptimize>::BFOptimizeBase;

};

}
