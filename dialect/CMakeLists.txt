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

# Create directory for our built tablegen files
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

# Define an executable to generate
add_executable( bf-opt
    # Our executables source files
    lib/Stack/StackDialect.cpp
    lib/Stack/StackOps.cpp
    lib/Stack/LowerStackToMemRef.cpp
    lib/Stack/StackOptimize.cpp
    lib/Stack/StackPasses.cpp
    tools/bf-opt.cpp
)
# Tell CMake that it should perform TableGen before compiling our executable
add_dependencies( bf-opt
    StackDialectIncGen
    StackOpsIncGen
    StackPDLLIncGen
)

# Which libraries it should link our executable to
target_link_libraries( bf-opt PRIVATE
    MLIROptLib
    MLIRIR
    MLIRPass
    MLIRTransforms
    MLIRFuncTransforms
    MLIRParser
    MLIRSupport
    MLIRArithDialect
    MLIRControlFlowDialect
    MLIRFuncDialect
    MLIRIndexDialect
    MLIRLLVMDialect
    MLIRMemRefDialect
    MLIRSCFDialect
    MLIRPDLDialect
    MLIRPDLInterpDialect
    MLIRRewritePDL
)


# Do the same but for the lsp executable
add_executable( bf-lsp-server
    lib/Stack/StackDialect.cpp
    lib/Stack/StackOps.cpp
    tools/bf-lsp-server.cpp
)
add_dependencies( bf-lsp-server
    StackDialectIncGen
    StackOpsIncGen
)

target_link_libraries( bf-lsp-server PRIVATE
    MLIROptLib
    MLIRLspServerLib
    MLIRIR
    MLIRPass
    MLIRTransforms
    MLIRFuncTransforms
    MLIRParser
    MLIRSupport
    MLIRArithDialect
    MLIRControlFlowDialect
    MLIRFuncDialect
    MLIRIndexDialect
    MLIRLLVMDialect
    MLIRMemRefDialect
    MLIRSCFDialect
)
