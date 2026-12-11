#ifndef BF_DIALECT_TD
#define BF_DIALECT_TD

include "mlir/IR/DialectBase.td"
include "mlir/IR/AttrTypeBase.td"

def BF_Dialect : Dialect {
    let name = "bf";
    let summary = "A dialect for brainfuck operations";
    let cppNamespace = "::mlir::bf";

    let useDefaultTypePrinterParser = 1;
}

def BF_TapeType : TypeDef<BF_Dialect, "Tape"> {
    let mnemonic = "tape";
    let summary = "A memory tape object in brainfuck";
    // !bf.tape
}

#endif // BF_DIALECT_TD
