
!state = memref<256xi8>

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

func.func @incr_ptr(%pointer: index) -> index {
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

