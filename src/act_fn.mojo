def step[dtype: DType, width: Int](x: SIMD[dtype, width]) -> SIMD[dtype, width]:
    var mask = x.le(0)

    return mask.select(Scalar[dtype](0), Scalar[dtype](1))

def main() raises:
    var x: SIMD[DType.float64, 4] = [-0.5 , 0, 0.5, 1]

    var result = step[width=4](x)

    print(t"結果: {result}")