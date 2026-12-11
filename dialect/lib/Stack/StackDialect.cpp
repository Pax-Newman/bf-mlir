
#include "Stack/StackDialect.h"
#include "Stack/StackOps.h"

#include "mlir/IR/Builders.h"
#include "mlir/IR/DialectImplementation.h"
#include "llvm/ADT/TypeSwitch.h"

#include "Stack/StackDialect.cpp.inc"

#define GET_TYPEDEF_CLASSES
#include "Stack/StackTypes.cpp.inc"

namespace mlir::stack {

void StackDialect::initialize() {
    addTypes<
    #define GET_TYPEDEF_LIST
    #include "Stack/StackTypes.cpp.inc"
    >();

    addOperations<
    #define GET_OP_LIST
    #include "Stack/StackOps.cpp.inc"
    >();
}

} // namespace mlir::stack
