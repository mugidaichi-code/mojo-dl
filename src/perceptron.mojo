from matrix import Matrix

def AND(x1: Matrix, x2: Matrix) -> Matrix:
    comptime W1: Float32 = 0.5
    comptime W2: Float32 = 0.5
    comptime BIAS: Float32 = -0.7

    #matrixに行列同士の和積機能を追加したら機能する
    var y = x1*W1 + x2*W2 + BIAS
    print(t"y_AND: {y.data}")
    return y.le(0)

def NAND(x1: Matrix, x2: Matrix) -> Matrix:
    comptime W1: Float32 = -0.5
    comptime W2: Float32 = -0.5
    comptime BIAS: Float32 = 0.7

    var y = x1*W1 + x2*W2 + BIAS
    print(t"y_NAND: {y.data}")
    return y.le(0)

def OR(x1: Matrix, x2:Matrix) -> Matrix:
    comptime W1: Float32 = 0.5
    comptime W2: Float32 = 0.5
    comptime BIAS: Float32 = -0.2

    var y = x1*W1 + x2*W2 + BIAS
    print(t"y_OR: {y.data}")
    return y.le(0)

def XOR(x1: Matrix, x2: Matrix) -> Matrix:
    var m1 = NAND(x1, x2)
    var m2 = OR(x1, x2)

    var y = AND(m1, m2)

    return y^
