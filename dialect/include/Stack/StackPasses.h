#pragma once

#include <memory>

namespace mlir {

class Pass;

}

namespace mlir::stack {

std::unique_ptr<mlir::Pass> createLowerStackToMemRefPass();
std::unique_ptr<mlir::Pass> createStackOptimizePass();

void registerStackPasses();

} // namespace mlir::stack
