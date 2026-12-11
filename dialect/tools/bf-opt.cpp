#include "BF/BFDialect.h"
#include "BF/BFPasses.h"
#include "Stack/StackDialect.h"
#include "Stack/StackPasses.h"
#include "mlir/Dialect/Arith/IR/Arith.h"
#include "mlir/Dialect/ControlFlow/IR/ControlFlow.h"
#include "mlir/Dialect/Func/IR/FuncOps.h"
#include "mlir/Dialect/Index/IR/IndexDialect.h"
#include "mlir/Dialect/LLVMIR/LLVMDialect.h"
#include "mlir/Dialect/MemRef/IR/MemRef.h"
#include "mlir/Dialect/SCF/IR/SCF.h"
#include "mlir/IR/DialectRegistry.h"
#include "mlir/Tools/mlir-opt/MlirOptMain.h"

int main (int argc, char *argv[]) {

    mlir::DialectRegistry registry;

    registry.insert<
        mlir::bf::BFDialect,
        mlir::stack::StackDialect,
        mlir::arith::ArithDialect,
        mlir::cf::ControlFlowDialect,
        mlir::func::FuncDialect,
        mlir::index::IndexDialect,
        mlir::LLVM::LLVMDialect,
        mlir::memref::MemRefDialect,
        mlir::scf::SCFDialect
        >();

    mlir::stack::registerStackPasses();
    mlir::bf::registerBFPasses();

    return mlir::asMainReturnCode(
        mlir::MlirOptMain(argc, argv, "bf-mlir optimizer\n", registry)
    );
}

