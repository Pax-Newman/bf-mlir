#ifndef STACK_DIALECT_TD
#define STACK_DIALECT_TD

include "mlir/IR/DialectBase.td"
include "mlir/IR/AttrTypeBase.td"

def Stack_Dialect : Dialect {
    let name = "stack";
    let summary = "A simple dialect for stack operations";
    let cppNamespace = "::mlir::stack";

    let useDefaultTypePrinterParser = 1;
}

def Stack_StackType : TypeDef<Stack_Dialect, "Stack"> {
    let mnemonic = "stack";
    let summary = "A stack holding elements of a given type";
    // !stack.stack<256, f32>
    let parameters = (ins "int64_t":$capacity, "Type":$elementType);
    let assemblyFormat = "`<` $capacity `,` $elementType `>`";
}

#endif // STACK_DIALECT_TD
