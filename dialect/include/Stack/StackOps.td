#ifndef STACK_OPS_TD
#define STACK_OPS_TD

include "Stack/StackDialect.td"
include "mlir/IR/OpBase.td"

def Stack_AllocOp : Op<Stack_Dialect, "alloc"> {
    let summary = "Allocate a new stack";
    let arguments = (ins);
    let results = (outs Stack_StackType:$stack);
    // %stack = stack.alloc : !stack.stack<256, f32>
    let assemblyFormat = "attr-dict `:` type($stack)";
}

def Stack_DeAllocOp : Op<Stack_Dialect, "dealloc"> {
    let summary = "De-Allocate a stack";
    let arguments = (ins Stack_StackType:$stack);
    let results = (outs);
    // stack.dealloc %stack : !stack.stack<256, f32>
    let assemblyFormat = "$stack attr-dict `:` type($stack)";
}

def Stack_PushOp : Op<Stack_Dialect, "push"> {
    let summary = "Push a value onto the stack";
    let arguments = (ins Stack_StackType:$stack, AnyType:$value);
    let results = (outs);
    // stack.push %value to %stack : f32 -> !stack.stack<256, f32>
    let assemblyFormat = "$value `to` $stack attr-dict `:` type($value) `->` type($stack)  ";
}

def Stack_PopOp : Op<Stack_Dialect, "pop"> {
    let summary = "Pop a value from the top of the stack";
    let arguments = (ins Stack_StackType:$stack);
    let results = (outs AnyType:$value);
    // %value = stack.pop %stack : !stack.stack<256, f32> -> f32
    let assemblyFormat = "$stack attr-dict `:` type($stack) `->` type($value)";
}

// TODO: Add more ops like stack.peek or stack.is_empty

#endif
