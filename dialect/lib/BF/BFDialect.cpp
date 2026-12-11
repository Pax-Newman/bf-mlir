
#include "BF/BFDialect.h"
#include "BF/BFOps.h"

#include "mlir/IR/Builders.h"
#include "mlir/IR/DialectImplementation.h"
#include "llvm/ADT/TypeSwitch.h"

#include "BF/BFDialect.cpp.inc"

#define GET_TYPEDEF_CLASSES
#include "BF/BFTypes.cpp.inc"

namespace mlir::bf {

void BFDialect::initialize() {
    addTypes<
    #define GET_TYPEDEF_LIST
    #include "BF/BFTypes.cpp.inc"
    >();

    addOperations<
    #define GET_OP_LIST
    #include "BF/BFOps.cpp.inc"
    >();
}

} // namespace mlir::bf
