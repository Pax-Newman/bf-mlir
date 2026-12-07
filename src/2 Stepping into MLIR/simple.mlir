
func.func @loop_add() -> (index) {
    %init = index.constant 0
    %lowerbound = index.constant 0
    %upperbound = index.constant 10
    %step = index.constant 1

    %sum = scf.for %iv = %lowerbound to %upperbound step %step iter_args(%acc = %init) -> (index) {
        %sum_next = arith.addi %acc, %iv : index
        scf.yield %sum_next : index
    }

    return %sum : index

}

func.func @relu(%x : f32) -> f32 {
    %floor = arith.constant 0.0 : f32
    %y = arith.maximumf %x, %floor : f32

    return %y : f32
}

func.func @gelu(%x : f32) -> f32 {
    %pow = arith.constant 3.0 : f32
    %1 = math.powf %x, %pow : f32

    %magic = arith.constant 0.044715 : f32
    %2 = arith.mulf %1, %magic : f32

    %3 = arith.addf %x, %2 : f32

    %pi = arith.constant 3.14159 : f32
    %c2 = arith.constant 2.0 : f32
    %two_over_pi = arith.divf %c2, %pi : f32
    %sqrt_of_two_over_pi = math.sqrt %two_over_pi : f32

    %4 = math.tanh %sqrt_of_two_over_pi : f32

    %c1 = arith.constant 1.0 : f32
    %5 = arith.addf %4, %c1 : f32

    %x_over_two = arith.divf %x, %c2 : f32
    
    %6 = arith.mulf  %x_over_two, %5 : f32

    return %6 : f32
}

func.func @sum_arr(%arr: memref<1024xf32>) -> f32 {
    %c0 = index.constant 0
    %c1024 = index.constant 1024
    %step = index.constant 1

    %init = arith.constant 0.0 : f32

    %sum = scf.for %iv = %c0 to %c1024 step %step iter_args(%acc = %init) -> (f32) {
        %0 = memref.load %arr[%iv] : memref<1024xf32>

        %sum_next = arith.addf %acc, %0 : f32

        scf.yield %sum_next : f32
    }

    return %sum : f32
}

func.func @main() -> i32 {
    %out = call @loop_add() : () -> index
    %out_i32 = arith.index_cast %out : index to i32

    func.return %out_i32 : i32
}
