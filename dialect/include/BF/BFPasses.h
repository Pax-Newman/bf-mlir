
#pragma once
#include "mlir/Pass/Pass.h"
#include "mlir/Pass/PassRegistry.h"

namespace mlir::bf {

#define GEN_PASS_DECL
#include "BF/BFPasses.h.inc"

#define GEN_PASS_REGISTRATION
#include "BF/BFPasses.h.inc"

}

