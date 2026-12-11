
!program = memref<?xi8>
!state = memref<256xi8>
!loop_stk = !stack.stack<256, index>

func.func private @getchar() -> i32
func.func private @putchar(i32) -> i32

func.func @increment(%state: !state, %pointer: index) {
    %c1 = arith.constant 1 : i8
    %cur_val = memref.load %state[%pointer] : !state

    %next_val = arith.addi %cur_val, %c1 : i8

    memref.store %next_val, %state[%pointer] : !state

    func.return
}

func.func @decrement(%state: !state, %pointer: index) {
    %c1 = arith.constant 1 : i8
    %cur_val = memref.load %state[%pointer] : !state

    %next_val = arith.subi %cur_val, %c1 : i8

    memref.store %next_val, %state[%pointer] : !state

    func.return
}

func.func @inc_ptr(%pointer: index) -> index {
    %c1 = arith.constant 1 : i8

    %pointer_i8 = arith.index_castui %pointer : index to i8
    %next_i8 = arith.addi %pointer_i8, %c1 : i8
    %next = arith.index_castui %next_i8 : i8 to index

    func.return %next : index
}

func.func @dec_ptr(%pointer: index) -> index {
    %c1 = arith.constant 1 : i8

    %pointer_i8 = arith.index_castui %pointer : index to i8
    %next_i8 = arith.subi %pointer_i8, %c1 : i8
    %next = arith.index_castui %next_i8 : i8 to index

    func.return %next : index
}

func.func @read_byte(%state: !state, %ptr: index) {
    %input = func.call @getchar() : () -> i32

    %byte = arith.trunci %input : i32 to i8
    memref.store %byte, %state[%ptr] : !state

    func.return
}


func.func @write_byte(%state: !state, %ptr: index) {
    %byte = memref.load %state[%ptr] : !state

    %output = arith.extui %byte : i8 to i32

    func.call @putchar(%output) : (i32) -> i32

    func.return
}

func.func @jmp_fwd(%program: !program, %offset: index) -> index {

    %c0 = index.constant 0
    %c1 = index.constant 1
    %size = memref.dim %program, %c0 : !program
    %idx_init = index.add %offset, %c1
    %onstack_init = index.constant 1

    // Read through the program until we reach the matching `]`
    %final_idx, %_ = scf.while (%idx = %idx_init, %onstack = %onstack_init) : (index, index) -> (index,
    index) {
        // Iterate until we've gone out of bounds in the program buffer
        %in_bounds = arith.cmpi ult, %idx, %size : index
        // Iterate until we've found the matching `]`
        %not_matched = arith.cmpi ne, %onstack, %c0 : index
        %cond = arith.andi %in_bounds, %not_matched : i1
        scf.condition(%cond) %idx, %onstack : index, index
    } do {
    ^bb0(%idx: index, %onstack: index):
        %instr = memref.load %program[%idx] : !program
        %instr_index = arith.index_castui %instr : i8 to index
        %next_onstack = scf.index_switch %instr_index -> index
        case 91 { // [
            // "push" an item onto the stack if we found another `[`
            %n = index.add %onstack, %c1
            scf.yield %n : index
        }
        case 93 { // ]
            // "pop" an item from the stack if we found another `[`
            %n = index.sub %onstack, %c1
            scf.yield %n : index
        }
        default {
            scf.yield %onstack : index
        }

        %next_idx = index.add %idx, %c1
        scf.yield %next_idx, %next_onstack : index, index
    }

    func.return %final_idx : index
}



func.func @run(%state: !state, %program: !program)
    attributes {llvm.emit_c_interface} {

    %stk = stack.alloc : !loop_stk

    %c0 = index.constant 0
    %size = memref.dim %program, %c0 : !program

    // Evaluate the program until we reach the end
    %idx_init = index.constant 0
    %ptr_init = index.constant 0
    %final_idx, %final_ptr = scf.while (%idx = %idx_init, %ptr = %ptr_init) : (index, index) -> (index, index) {

        // Continue iterating if the index is within the bounds of the program still
        %is_in_bounds = arith.cmpi ult, %idx, %size : index
        scf.condition(%is_in_bounds) %idx, %ptr : index, index

    } do {
    ^bb0(%idx: index, %ptr: index):

        %c1 = index.constant 1

        // Load next instruction
        %instr = memref.load %program[%idx] : !program
        %instr_index = arith.index_castui %instr : i8 to index

        // Execute instruction
        %next_idx, %next_ptr = scf.index_switch %instr_index -> index, index
        case 43 { // +
            func.call @increment(%state, %ptr) : (!state, index) -> ()

            %next_idx = index.add %idx, %c1
            scf.yield %next_idx, %ptr : index, index
        }
        case 45 { // -
            func.call @decrement(%state, %ptr) : (!state, index) -> ()

            %next_idx = index.add %idx, %c1
            scf.yield %next_idx, %ptr : index, index
        }
        case 44 { // ,
            func.call @read_byte(%state, %ptr) : (!state, index) -> ()

            %next_idx = index.add %idx, %c1
            scf.yield %next_idx, %ptr : index, index
        }
        case 46 { // .
            func.call @write_byte(%state, %ptr) : (!state, index) -> ()

            %next_idx = index.add %idx, %c1
            scf.yield %next_idx, %ptr : index, index
        }
        case 60 { // <
            %next_ptr = func.call @dec_ptr(%ptr) : (index) -> index

            %next_idx = index.add %idx, %c1
            scf.yield %next_idx, %next_ptr : index, index
        }
        case 62 { // >
            %next_ptr = func.call @inc_ptr(%ptr) : (index) -> index

            %next_idx = index.add %idx, %c1
            scf.yield %next_idx, %next_ptr : index, index
        }
        case 91 { // [

            // If the current byte == 0, jump to the matching `]`
            %val = memref.load %state[%ptr] : !state
            %c0i8 = arith.constant 0 : i8
            %cond = arith.cmpi eq, %val, %c0i8 : i8
            %next_idx = scf.if %cond -> index {
                %next_idx = func.call @jmp_fwd(%program, %idx) : (!program, index) -> index
                scf.yield %next_idx : index

            } else {
                // If we don't jump forwards, then log this index in the stack
                stack.push %idx to %stk : index -> !loop_stk

                %next_idx = index.add %idx, %c1
                scf.yield %next_idx : index
            }

            scf.yield %next_idx, %ptr : index, index
        }
        case 93 { // ]
            // Pop the index of the matching prior `[`
            %match_idx = stack.pop %stk : !loop_stk -> index

            // If the current byte != 0, jump to the matching `[`
            %val = memref.load %state[%ptr] : !state
            %c0i8 = arith.constant 0 : i8
            %cond = arith.cmpi ne, %val, %c0i8 : i8
            %next_idx = scf.if %cond -> index {
                scf.yield %match_idx : index
            } else {
                %next_idx = index.add %idx, %c1
                scf.yield %next_idx : index
            }
            scf.yield %next_idx, %ptr : index, index
        }
        default {
            %next_idx = index.add %idx, %c1
            scf.yield %next_idx, %ptr : index, index
        }

        // Yield back to condition check
        scf.yield %next_idx, %next_ptr : index, index
    }

    // Clean up and return
    stack.dealloc %stk : !loop_stk

    func.return
}

