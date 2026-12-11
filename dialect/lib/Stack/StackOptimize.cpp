#include "Stack/StackDialect.h"
#include "Stack/StackOps.h"
#include "Stack/StackPasses.h"

#include "mlir/Dialect/PDL/IR/PDL.h"
#include "mlir/Dialect/PDLInterp/IR/PDLInterp.h"
#include "mlir/IR/PatternMatch.h"
#include "mlir/Parser/Parser.h"
#include "mlir/Pass/Pass.h"
#include "mlir/Transforms/GreedyPatternRewriteDriver.h"
#include <memory>


using namespace mlir;

#include "Stack/StackPatterns.h.inc"

namespace mlir::stack {

struct StackOptimizePass
    : public PassWrapper<StackOptimizePass, OperationPass<ModuleOp>> {

    StringRef getArgument() const final { return "stack-optimize";}

    StringRef getDescription() const final { return "Run PDLL peephole optimizations on the stack dialect"; }

    void getDependentDialects(DialectRegistry &registry) const override {
        registry.insert<pdl::PDLDialect, pdl_interp::PDLInterpDialect>();
    }

    void runOnOperation() override {
        RewritePatternSet patterns(&getContext());
        populateGeneratedPDLLPatterns(patterns);

        if (failed(applyPatternsGreedily(getOperation(), std::move(patterns)))) 
            signalPassFailure();
    }
};

std::unique_ptr<mlir::Pass> createStackOptimizePass() {
    return std::make_unique<StackOptimizePass>();
}

} // namespace mlir::stack

