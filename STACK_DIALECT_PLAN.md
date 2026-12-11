# Stack Dialect Execution Plan

> **Historical Reference:** This was the initial Track 1 execution plan, now completed and documented in [`.education/01`–`06`](.education/README.md). API snippets below have been kept aligned with Homebrew LLVM/MLIR 23.1.7.

**Goal:** Build a minimal custom MLIR dialect (`stack`) in C++ + TableGen, lower it to `memref`/`index`/`arith` via a custom `bf-opt` tool, and use it in `src/bf.mlir` to support `[` / `]` loops in the Brainfuck VM.

---

## Target IR Design

What you'll be able to write in `src/bf.mlir`:

```mlir
%stk = stack.alloc : !stack.stack<index>
stack.push %stk, %idx : !stack.stack<index>
%open_idx = stack.pop %stk : !stack.stack<index> -> index
stack.dealloc %stk : !stack.stack<index>
```

---

## Proposed Directory Layout

Keep the compiler code separate from `src/` (which holds the Brainfuck VM):

```text
bf-mlir/
├── dialect/
│   ├── CMakeLists.txt
│   ├── include/Stack/
│   │   ├── StackDialect.td      # Dialect definition
│   │   ├── StackDialect.h       # C++ header including generated .h.inc
│   │   ├── StackOps.td          # stack.alloc, stack.push, stack.pop, stack.dealloc
│   │   ├── StackOps.h
│   │   ├── StackPatterns.pdll   # PDLL peephole patterns (e.g., push+pop)
│   │   └── StackPasses.h        # Pass registration declaration
│   ├── lib/Stack/
│   │   ├── StackDialect.cpp
│   │   ├── StackOps.cpp
│   │   ├── LowerStackToMemRef.cpp
│   │   └── StackOptimize.cpp    # Runs PDLL-generated rewrite patterns
│   └── tools/
│       └── bf-opt.cpp           # Custom mlir-opt binary (~35 lines)
├── src/bf.mlir
└── mise.toml
```

---

## Phased Execution Plan

### Phase 1: Minimal CMake + `bf-opt` Skeleton
Get C++ compiling against your Homebrew LLVM/MLIR install before writing any dialect code.

1. Create `dialect/CMakeLists.txt` using your installed CMake packages:
   - `/opt/homebrew/opt/llvm/lib/cmake/llvm`
   - `/opt/homebrew/opt/llvm/lib/cmake/mlir`
2. Write `dialect/tools/bf-opt.cpp`:
   - Initialize `mlir::DialectRegistry` and register standard dialects (`func`, `arith`, `index`, `memref`, `scf`, `cf`, `llvm`).
   - Call `mlir::asMainReturnCode(mlir::MlirOptMain(argc, argv, "bf-mlir optimizer\n", registry))`.
3. Build with CMake (`cmake -B build-opt -S dialect ... && cmake --build build-opt`).

**Done when:** `./build-opt/bf-opt src/bf.mlir` parses and prints `src/bf.mlir` without errors.

---

### Phase 2: Define the `stack` Dialect & `!stack.stack<T>` Type
1. Create `StackDialect.td`:
   - Define `Stack_Dialect` with `name = "stack"` and `cppNamespace = "::mlir::stack"`.
   - Set `let useDefaultTypePrinterParser = 1;` so TableGen generates type parsing/printing for you.
2. Define `!stack.stack<elementType>` (in `StackTypes.td` or `StackDialect.td`):
   - Parameter: `Type:$elementType`
   - Assembly format: `` `<` $elementType `>` ``
3. Add `mlir_tablegen(...)` rules in `CMakeLists.txt` to generate `StackDialect.h.inc` / `.cpp.inc` and `StackTypes.h.inc` / `.cpp.inc`.
4. Register `mlir::stack::StackDialect` in `bf-opt.cpp`.

**Done when:** `bf-opt` successfully parses a test `.mlir` file containing `func.func private @test(!stack.stack<index>)`.

---

### Phase 3: Define Stack Operations
Define 4 ops in `StackOps.td`:

1. `stack.alloc` (`Stack_AllocOp`):
   - Results: `$result` (`Stack_StackType`)
   - Assembly format: `attr-dict `:` type($result)`
2. `stack.push` (`Stack_PushOp`):
   - Operands: `$stack` (`Stack_StackType`), `$value` (`AnyType`)
   - Assembly format: `$stack `,` $value attr-dict `:` type($stack) `,` type($value)` *(or custom type constraint matching `$stack`'s element type)*
3. `stack.pop` (`Stack_PopOp`):
   - Operands: `$stack` (`Stack_StackType`)
   - Results: `$result` (`AnyType`)
   - Assembly format: `$stack attr-dict `:` type($stack) `->` type($result)`
4. `stack.dealloc` (`Stack_DeallocOp`):
   - Operands: `$stack` (`Stack_StackType`)
   - Assembly format: `$stack attr-dict `:` type($stack)`

> **Important MLIR gotcha:** Do **not** mark `push`, `pop`, or `dealloc` as `Pure` (or `NoMemoryEffect`). They mutate state, so without memory-effect traits (or leaving `Pure` off), MLIR's dead-code elimination will silently delete them.

**Done when:** `bf-opt` parses and round-trips a small `test_stack.mlir` file using `alloc`, `push`, `pop`, and `dealloc`.

---

### Phase 4: Write the `LowerStackToMemRef` Pass
Lower `stack` ops to `memref` + `index` + `arith` so `mlir-opt`'s existing `--finalize-memref-to-llvm` pipeline can compile them.

#### Recommended v1 representation (keep it simple!)
Map `!stack.stack<T>` **1-to-1** to `memref<257xT>` (e.g., `memref<257xindex>`):
- **Slot `0`** stores the current stack pointer `sp` (initialized to `1`).
- **Slots `1..256`** store the pushed elements.

Why? A 1-to-1 type mapping avoids 1-to-N `TypeConverter` complexity for your first pass:
- `stack.alloc` → `memref.alloc() : memref<257xindex>` + `memref.store %c1, %buf[%c0]`
- `stack.push %s, %v` → load `sp` from `%s[%c0]`, `memref.store %v, %s[%sp]`, store `sp + 1` back to `%s[%c0]`
- `stack.pop %s` → load `sp` from `%s[%c0]`, `sp_prev = sp - 1`, store `sp_prev` to `%s[%c0]`, `memref.load %s[%sp_prev]`
- `stack.dealloc %s` → `memref.dealloc %s`

*(Later, once this works, you can upgrade to dynamic sizing or a 1-to-2 `(memref<?xT>, memref<index>)` representation if you want.)*

#### Implementation steps
1. Write a `TypeConverter` that converts `StackType` → `MemRefType::get({257}, stackType.getElementType())`.
2. Write 4 `OpConversionPattern` classes (`AllocLowering`, `PushLowering`, `PopLowering`, `DeallocLowering`).
3. Set up a `ConversionTarget` marking `StackDialect` illegal and `memref` / `index` / `arith` legal, then call `applyPartialConversion(...)`.
4. Register `--lower-stack-to-memref` in `bf-opt.cpp`.

**Done when:** Running `bf-opt test_stack.mlir --lower-stack-to-memref` outputs valid `memref`/`index` IR with no `stack.*` ops remaining, and `mlir-opt` lowers it cleanly to LLVM IR.

---

### Phase 5: Add a PDLL Peephole Optimization Pass
Get hands-on with `mlir-pdll` for high-level dialect rewrites before lowering `stack` to `memref`.

1. Create `dialect/include/Stack/StackPatterns.pdll`:
   - Include `StackOps.td` so PDLL knows about your ops.
   - Write a pattern that eliminates redundant adjacent `push` + `pop` on the same stack (in `bf.mlir`, this corresponds to an empty `[]` loop or canceling stack operations):
     ```pdll
     #include "Stack/StackOps.td"

     Pattern EliminatePushPop {
       let push = op<stack.push>(stk: Value, val: Value);
       let pop = op<stack.pop>(stk);
       // Check/replace when pop immediately follows push:
       replace pop with val;
       erase push;
     }
     ```
     *(Note: you'll want a small C++ or PDLL constraint verifying `push` and `pop` are adjacent in the same block so no other `push`/`pop` on `stk` happens in between.)*
2. Add an `mlir-pdll` rule in `CMakeLists.txt` (`mlir-pdll -x=cpp ... -o StackPatterns.h.inc`) to compile `.pdll` into a C++ header.
3. Create `dialect/lib/Stack/StackOptimize.cpp`:
   - Include `StackPatterns.h.inc`.
   - Call `populateGeneratedPDLLPatterns(patterns)` and `applyPatternsGreedily(getOperation(), std::move(patterns))`.
   - Register `--stack-optimize` in `bf-opt.cpp`.

**Done when:** Running `bf-opt test_peephole.mlir --stack-optimize` collapses adjacent `stack.push` + `stack.pop` into the pushed value.

---

### Phase 6: Integrate into `mise.toml` & Brainfuck Loops
1. Add a `build-opt` task (and update `compile-dll`) in `mise.toml`:
   ```sh
   ./build-opt/bf-opt "src/bf.mlir" --stack-optimize --lower-stack-to-memref \
   | mlir-opt --convert-scf-to-cf ...
   ```
2. In `src/bf.mlir`, use `stack.alloc`, `stack.push`, `stack.pop`, `stack.dealloc` in a pre-pass over `%program` to populate a `jump_table: memref<?xindex>` mapping each `[` index to its matching `]` index (and vice versa).
3. Implement `case 91` (`[`) and `case 93` (`]`) in the `scf.index_switch` loop using `jump_table[%idx]`.
4. Add Brainfuck loop tests (e.g., `[->+<]`, nested loops, hello world) in `tests/test_bf.py` and run `pytest`.

---

## Quick C++ / MLIR Cheat Sheet (for non-C++ devs)

- **`.h` vs `.cpp`:** Headers (`.h`) declare types/functions; `.cpp` files implement them.
- **`.inc` files:** You don't write these—CMake runs `mlir-tblgen` on `.td` files to generate `.h.inc` and `.cpp.inc`, which you `#include` via macros like `#define GET_OP_CLASSES`.
- **`LogicalResult`:** MLIR passes/patterns return `success()` or `failure()` instead of exceptions. `if (failed(applyPartialConversion(...))) return signalPassFailure();` is the standard pattern.
- **Creating ops in a pass:** Inside `matchAndRewrite(...)`, use `memref::AllocOp::create(rewriter, loc, ...)` (LLVM 23's replacement for deprecated `rewriter.create<OpTy>(...)`) and finish with `rewriter.replaceOp(op, newValue)` (or `rewriter.eraseOp(op)` for ops with no result like `push`).
