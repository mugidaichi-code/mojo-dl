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
        ptr_out.unsafe_store[width=width](i, 1 / (1 + exp(-ptr.unsafe_load[width=width](i))))
    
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
            SIMD[DType.float32, width](0.0),
            val,
        )
        ptr_out.unsafe_store[width=width](i, res)

    vectorize[x.simd_w](x.rows * x.cols, compute)

    return out^
    
def softmax(x: Matrix) -> Matrix:
    var out = Matrix(x.rows, x.cols)
    if x.rows == 0 or x.cols == 0:
        return out^

    var ptr = x.data.unsafe_ptr()
    var ptr_out = out.data.unsafe_ptr()

    for r in range(x.rows):
        var row_ptr = ptr.unsafe_offset(r * x.cols)
        var row_out = ptr_out.unsafe_offset(r * x.cols)

        var max_val = row_ptr[unsafe_offset=0]
        def find_max[width: Int](c: Int) {mut}:
            var v = row_ptr.unsafe_load[width=width](c).reduce_max()
            if v>max_val:
                max_val = v 
        
        vectorize[x.simd_w](x.cols, find_max)

        var sum_exp = max_val * 0
        def compute_exp[width: Int](c: Int) {mut}:
            var e = exp(row_ptr.unsafe_load[width=width](c) - max_val)
            row_out.unsafe_store[width=width](c, e)
            sum_exp += e.reduce_add()
        
        vectorize[x.simd_w](x.cols, compute_exp)

        var inv_sum = 1 / sum_exp
        def normalize[width: Int](c: Int) {imm}:
            row_out.unsafe_store[width=width](c, row_out.unsafe_load[width=width](c) * inv_sum)
        
        vectorize[x.simd_w](x.cols, normalize)
    
    return out^
