# Basic CMake config
cmake_minimum_required(VERSION 3.20)
project(bf-mlir-dialect LANGUAGES CXX C)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED YES)
set(CMAKE_EXPORT_COMPILE_COMMANDS ON)

find_package(MLIR REQUIRED CONFIG)

# Add MLIR CMake macros
list(APPEND CMAKE_MODULE_PATH "${MLIR_CMAKE_DIR}")
list(APPEND CMAKE_MODULE_PATH "${LLVM_CMAKE_DIR}")
include(AddLLVM)
include(TableGen)
include(AddMLIR)

# Add our source dirs
include_directories(
    ${LLVM_INCLUDE_DIRS}
    ${MLIR_INCLUDE_DIRS}
    ${CMAKE_CURRENT_SOURCE_DIR}/include
    ${CMAKE_CURRENT_BINARY_DIR}/include
)
add_definitions(${LLVM_DEFINITIONS})

# Stack Dialect Library
file(MAKE_DIRECTORY ${CMAKE_CURRENT_BINARY_DIR}/include/Stack)

# Run tblgen on our stack dialect
set(LLVM_TARGET_DEFINITIONS include/Stack/StackDialect.td)
mlir_tablegen(include/Stack/StackDialect.h.inc   -gen-dialect-decls)
mlir_tablegen(include/Stack/StackDialect.cpp.inc -gen-dialect-defs)
mlir_tablegen(include/Stack/StackTypes.h.inc     -gen-typedef-decls -typedefs-dialect=stack)
mlir_tablegen(include/Stack/StackTypes.cpp.inc   -gen-typedef-defs  -typedefs-dialect=stack)
add_public_tablegen_target(StackDialectIncGen)

set(LLVM_TARGET_DEFINITIONS include/Stack/StackOps.td)
mlir_tablegen(include/Stack/StackOps.h.inc   -gen-op-decls)
mlir_tablegen(include/Stack/StackOps.cpp.inc -gen-op-defs)
add_public_tablegen_target(StackOpsIncGen)

# Generate the header from our PDLL file
add_mlir_pdll_library(
    StackPDLLIncGen
    include/Stack/StackPatterns.pdll
    include/Stack/StackPatterns.h.inc
)

add_library( StackDialect STATIC
    lib/Stack/StackDialect.cpp
    lib/Stack/StackOps.cpp
    lib/Stack/LowerStackToMemRef.cpp
    lib/Stack/StackOptimize.cpp
    lib/Stack/StackPasses.cpp
)
add_dependencies( StackDialect
    StackDialectIncGen
    StackOpsIncGen
    StackPDLLIncGen
)
target_include_directories( StackDialect PUBLIC
    # Our source headers
    ${CMAKE_CURRENT_SOURCE_DIR}/include
    # The generated headers
    ${CMAKE_CURRENT_BINARY_DIR}/include
)
target_link_libraries( StackDialect PUBLIC
    MLIRIR
    MLIRPass
    MLIRSupport
)
target_link_libraries( StackDialect PRIVATE
    MLIRTransforms
    MLIRFuncTransforms
    MLIRParser
    MLIRArithDialect
    MLIRFuncDialect
    MLIRIndexDialect
    MLIRMemRefDialect
    MLIRPDLDialect
    MLIRPDLInterpDialect
    MLIRRewritePDL
)

# BF Dialect Library
file(MAKE_DIRECTORY ${CMAKE_CURRENT_BINARY_DIR}/include/BF)

# Dialect Tablegen
set(LLVM_TARGET_DEFINITIONS include/BF/BFDialect.td)
mlir_tablegen(include/BF/BFDialect.h.inc   -gen-dialect-decls)
mlir_tablegen(include/BF/BFDialect.cpp.inc -gen-dialect-defs)
mlir_tablegen(include/BF/BFTypes.h.inc     -gen-typedef-decls -typedefs-dialect=bf)
mlir_tablegen(include/BF/BFTypes.cpp.inc   -gen-typedef-defs  -typedefs-dialect=bf)
add_public_tablegen_target(BFDialectIncGen)

# Dialect Operations Tablegen
set(LLVM_TARGET_DEFINITIONS include/BF/BFOps.td)
mlir_tablegen(include/BF/BFOps.h.inc   -gen-op-decls)
mlir_tablegen(include/BF/BFOps.cpp.inc -gen-op-defs)
add_public_tablegen_target(BFOpsIncGen)

add_library( BFDialect STATIC
    lib/BF/BFDialect.cpp
    lib/BF/BFOps.cpp
)
add_dependencies( BFDialect
    BFDialectIncGen
    BFOpsIncGen
)
target_include_directories( BFDialect PUBLIC
    ${CMAKE_CURRENT_SOURCE_DIR}/include
    ${CMAKE_CURRENT_BINARY_DIR}/include
)
target_link_libraries( BFDialect PUBLIC
    MLIRIR
    MLIRSupport
)
target_link_libraries( BFDialect PRIVATE
    MLIRParser
    MLIRArithDialect
    MLIRFuncDialect
    MLIRIndexDialect
)


# BF Optimization Passes Library
set(LLVM_TARGET_DEFINITIONS include/BF/BFPasses.td)
mlir_tablegen(include/BF/BFPasses.h.inc -gen-pass-decls -name BF)
add_public_tablegen_target(BFPassesIncGen)

add_library( BFPasses STATIC
    lib/BF/BFOptimize.cpp
)
add_dependencies( BFPasses
    BFPassesIncGen
)
target_include_directories( BFPasses PUBLIC
    ${CMAKE_CURRENT_SOURCE_DIR}/include
    ${CMAKE_CURRENT_BINARY_DIR}/include
)
target_link_libraries( BFPasses PUBLIC
    BFDialect
    MLIRPass
)


# Define an executable to generate
add_executable( bf-opt
    # Our executables source files
    tools/bf-opt.cpp
)

# Which libraries it should link our executable to
target_link_libraries( bf-opt PRIVATE
    MLIROptLib
    BFPasses
    StackDialect
    MLIRArithDialect
    MLIRControlFlowDialect
    MLIRFuncDialect
    MLIRIndexDialect
    MLIRLLVMDialect
    MLIRMemRefDialect
    MLIRSCFDialect
)


# Do the same but for the lsp executable
add_executable( bf-lsp-server
    tools/bf-lsp-server.cpp
)
target_link_libraries( bf-lsp-server PRIVATE
    MLIRLspServerLib
    BFDialect
    StackDialect
    MLIRArithDialect
    MLIRControlFlowDialect
    MLIRFuncDialect
    MLIRIndexDialect
    MLIRLLVMDialect
    MLIRMemRefDialect
    MLIRSCFDialect
)
