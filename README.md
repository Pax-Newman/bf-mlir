# Brainfuck MLIR

This is a workbench repo for me to learn about MLIR in. To do so I've created a simple interpreter for the [Brainfuck](https://en.wikipedia.org/wiki/Brainfuck) language.

## Contents

 - `src/bf.mlir`
   - An interpreter for Brainfuck written purely in MLIR
 - `dialect/`
   - CPP source for a custom `stack` MLIR dialect for use in the interpreter
   - Has a pass to lower the stack dialect to memref operations
 - `mise.toml`
   - Configures the project tooling and defines tasks for building the project using [Mise](https://github.com/jdx/mise)
 - `tests/`
   - Contains Pytest tests for the interpreter

## How to build

This project is configured for a Mac with LLVM installed through Homebrew.
For any other setup you'll have to modify the `mise.toml` file to access the correct paths to LLVM libraries.

Besides that, all you need is Mise to get started.

```sh
# To build the whole project and compile the interpreter code into static object at bin/bf.so
mise run compile-dll

# If you just want to build the tooling for the custom dialect
mise run compile-tools

```
