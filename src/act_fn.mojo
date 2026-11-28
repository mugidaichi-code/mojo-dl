from matrix import Matrix
from std.sys import simd_width_of
from std.math import exp
from std.algorithm import vectorize

def step(x: Matrix) -> Matrix:
    return x.le(0)

def sigmoid(x: Matrix) -> Matrix:
    var out = Matrix(x.rows, x.cols)
    var ptr = x.data.unsafe_ptr()
    var ptr_out = out.data.unsafe_ptr()

    def compute[width: Int](i: Int) {imm}:
        ptr_out.unsafe_store[width=width](i, 1 / (1 + exp(ptr.unsafe_load[width=width](i))))
    
    vectorize[x.simd_w](x.rows * x.cols, compute)

    return out^

def relu(x: Matrix) -> Matrix:
    var out = Matrix(x.rows, x.cols)
    var ptr = x.data.unsafe_ptr()
    var ptr_out = out.data.unsafe_ptr()

    def compute[width: Int](i: Int) {imm}:
        var val = ptr.unsafe_load[width=width](i)
        var mask = val.le(0)
        var res = mask.select(
            SIMD[DType.float64, width](0.0),
            val,
        )
        ptr_out.unsafe_store[width=width](i, res)

    vectorize[x.simd_w](x.rows * x.cols, compute)

    return out^
    
