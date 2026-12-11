#pragma once

#include <memory>

namespace mlir {

class Pass;

}

namespace mlir::stack {

std::unique_ptr<mlir::Pass> createLowerStackToMemRefPass();

void registerStackPasses();

} // namespace mlir::stack
