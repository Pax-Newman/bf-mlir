
!state = memref<256xi8>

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


func.func @run(%state: !state, %program: memref<?xi8>)
    attributes {llvm.emit_c_interface} {

    // %state = memref.alloc() : !state

    // TODO: We need to initialize a piece of memory the same size as the program
    // that contains a list of paired jump indices

    // TODO: I think we'll also need to create a stack to store jump indices in while
    // we build the map referenced above (although we could probably operate with
    // just this stack)

    %c0 = index.constant 0
    %size = memref.dim %program, %c0 : memref<?xi8>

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
        %instr = memref.load %program[%idx] : memref<?xi8>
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
        // case 91 { // [
        // }
        // case 93 { // ]
        // }
        default {
            %next_idx = index.add %idx, %c1
            scf.yield %next_idx, %ptr : index, index
        }

        // Yield back to condition check
        scf.yield %next_idx, %next_ptr : index, index
    }

    // Clean up and return
    // memref.dealloc %state : memref<256xi8>

    func.return
}

