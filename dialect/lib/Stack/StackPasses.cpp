#include "Stack/StackPasses.h"
#include "mlir/Pass/Pass.h"
#include "mlir/Pass/PassRegistry.h"
#include <memory>

namespace mlir::stack {

void registerStackPasses() {
    registerPass([]() -> std::unique_ptr<Pass> {
        return createLowerStackToMemRefPass();
    });
    registerPass([]() -> std::unique_ptr<Pass> {
        return createStackOptimizePass();
    });
}

} // namespace mlir::stack
