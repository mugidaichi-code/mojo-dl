from std.algorithm import vectorize
from std.sys import simd_width_of
from std.os import abort

#毎回ポインタを確保する設計ってどうなんだろ？計算前に一回確保して使い回せないかな

#mulなど、copy()する設計を後に見直したい
#現在左側に行列を置かないと正常に演算できない->OK:X*w, NG:w*X これに関しては運用でどうにかするしかないかも

#copy()問題：オーバーロードで out を省略可能にした。「out を受け取る版」と「受け取らない版」の両方を用意します

struct Matrix(Copyable, Movable):
    var rows: Int
    var cols: Int
    var data: List[Float32]
    comptime simd_w = simd_width_of[DType.float32]()

    
    def __init__(out self, rows: Int, cols: Int, fill: Float32 = 0.0):
        self.rows = rows
        self.cols = cols
        self.data = List[Float32](length=rows * cols, fill=fill)

    #未テスト
    def __init__(out self, rows: Int, cols: Int, var data: List[Float32]):
        if len(data) != rows*cols:
            abort("dataの長さが rows * cols と一致しません")
        self.rows = rows
        self.cols = cols
        self.data = data^

    #未テスト
    def __init__(out self, var data: List[List[Float32]]):
        self.rows = len(data)
        self.cols = len(data[0]) if self.rows > 0 else 0
        self.data = []

        for r in range(self.rows):
            if len(data[r]) != self.cols:
                abort("すべての行の列数が同じである必要があります")
            for c in range(self.cols):
                self.data.append(data[r][c])

    @always_inline
    def __getitem__(self, r: Int, c: Int) -> Float32:
        return self.data[r * self.cols + c]
    
    @always_inline
    def __setitem__(mut self, r: Int, c: Int, val: Float32):
        self.data[r * self.cols + c] = val

    def __iadd__(mut self, scalar: Float32):
        var ptr = self.data.unsafe_ptr()

        def compute[width: Int](i: Int) {imm}:
            ptr.unsafe_store[width=width](i, ptr.unsafe_load[width=width](i) + scalar)
        
        vectorize[self.simd_w](self.rows * self.cols, compute)
    
    def __add__(self, scalar: Float32) -> Matrix:
        var out = Matrix(self.rows, self.cols)
        self.add(scalar, out)
        return out^
    
    def add(self, scalar: Float32, mut out: Matrix):
        var ptr = self.data.unsafe_ptr()
        var ptr_out = out.data.unsafe_ptr()

        def compute[width: Int](i: Int) {imm}:
            ptr_out.unsafe_store[width=width](i, ptr.unsafe_load[width=width](i) + scalar)

        vectorize[self.simd_w](self.rows*self.cols, compute)

    #行列同士の和
    def __iadd__(mut self, mat: Matrix):
        if self.rows != mat.rows or self.cols != mat.cols:
            abort("異なるサイズの行列")
        var ptr = self.data.unsafe_ptr()
        var ptr_mat = mat.data.unsafe_ptr()

        def compute[width: Int](i: Int) {imm}:
            ptr.unsafe_store[width=width](i, ptr.unsafe_load[width=width](i) + ptr_mat.unsafe_load[width=width](i))

        vectorize[self.simd_w](self.rows * self.cols, compute)

    def __add__(self, mat:Matrix) -> Matrix:
        var out = Matrix(self.rows, self.cols)
        self.add(mat, out)
        return out^

    def add(self, mat: Matrix, mut out: Matrix):
        var ptr = self.data.unsafe_ptr()
        var ptr_mat = mat.data.unsafe_ptr()
        var ptr_out = out.data.unsafe_ptr()

        def compute[width: Int](i: Int) {imm}:
            ptr_out.unsafe_store[width=width](i, ptr_mat.unsafe_load[width=width](i) + ptr.unsafe_load[width=width](i))

        vectorize[self.simd_w](self.rows*self.cols, compute)

    def __imul__(mut self, scalar: Float32):
        var ptr = self.data.unsafe_ptr()

        def compute[width: Int](i: Int) {imm}:
            ptr.unsafe_store[width=width](i, ptr.unsafe_load[width=width](i) * scalar)
        
        vectorize[self.simd_w](self.rows * self.cols, compute)

    def __mul__(self, scalar: Float32) -> Matrix:
        var out = Matrix(self.rows, self.cols)
        self.mul(scalar, out)
        return out^

    def mul(self, scalar: Float32, mut out: Matrix):
        var ptr = self.data.unsafe_ptr()
        var ptr_out = out.data.unsafe_ptr()

        def compute[width: Int](i: Int) {imm}:
            ptr_out.unsafe_store[width=width](i, ptr.unsafe_load[width=width](i) * scalar)

        vectorize[self.simd_w](self.rows*self.cols, compute)

    def __matmul__(self, mat: Matrix) -> Matrix:
        if self.cols != mat.rows:
            abort("計算不可能な行列") 

        var out =  Matrix(self.rows, mat.cols, fill=0.0)

        var ptr_b = mat.data.unsafe_ptr()
        var ptr_out = out.data.unsafe_ptr()

        #a_ikに対して、a_ik（スカラー）*[]b_k（ベクトル）を計算
        for i in range(self.rows):
            for k in range(self.cols):
                var a_ik = self[i, k]
                var b_row_offset = k * mat.cols
                var out_row_offset = i * out.cols

                def compute[width: Int](j: Int) {imm}:
                    var b_vec = ptr_b.unsafe_load[width=width](b_row_offset + j)
                    var out_vec = ptr_out.unsafe_load[width=width](out_row_offset + j)
                    ptr_out.unsafe_store(out_row_offset + j, out_vec + b_vec*a_ik)
                
                vectorize[self.simd_w](mat.cols, compute)

        return out^

    def le(self, scalar: Float32) -> Matrix:
        var out = Matrix(self.rows, self.cols, fill=0.0)

        var ptr = self.data.unsafe_ptr()
        var ptr_out = out.data.unsafe_ptr()

        def compute[width: Int](i: Int) {imm}:
            var vals = ptr.unsafe_load[width=width](i)
            var mask = vals.le(scalar)
            var res = mask.select(
                SIMD[DType.float32, width](0.0),
                SIMD[DType.float32, width](1.0),
            )
            ptr_out.unsafe_store[width=width](i, res)

        vectorize[self.simd_w](self.rows * self.cols, compute)

        return out^


def main() raises:
    var mat = Matrix(2, 2)
    print(t"行列: {mat.data}")

    mat[0, 1] = 5.0
    print(t"行列:{mat.data}")

    print(t"行列:{mat[0,1]}")
    
    var mat2 = Matrix(3,3, fill=1.0)
    var mat3 = Matrix(3,3, fill=2.0)

    print(t"mat2: {mat2.data}, mat3: {mat3.data}")

    mat2 += 2
    mat3 *= 2

    print(t"mat2: {mat2.data}, mat3: {mat3.data}")

    var mat4 = Matrix(4,4, fill=1.0)
    var mat5 = Matrix(4,4, fill=2.0)

    var mat6 = mat4 + 2
    var mat7 = mat5 * 2
    print(t"mat6: {mat6.data}, mat7: {mat7.data}, mat6+mat7={(mat6+mat7).data}")

    var mat8 = Matrix(2,3, fill=0.0)
    var mat9 = Matrix(3,2, fill=0.0)

    mat8.data = [1.0, 2.0, 3.0, 4.0, 5.0, 6.0]
    mat9.data = [1.0, 4.0, 2.0, 5.0, 3.0, 6.0]

    print(t"mat8@mat9: {(mat8@mat9).data}")
