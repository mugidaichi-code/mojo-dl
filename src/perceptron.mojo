from matrix import Matrix

def AND(x1: Matrix, x2: Matrix) -> Matrix:
    comptime W1: Float64 = 0.5
    comptime W2: Float64 = 0.5
    comptime BIAS: Float64 = -0.7

    #matrixに行列同士の和積機能を追加したら機能する
    var y = x1*W1 + x2*W2 + BIAS
    print(t"y_AND: {y.data}")
    return y.le(0)

def NAND(x1: Matrix, x2: Matrix) -> Matrix:
    comptime W1: Float64 = -0.5
    comptime W2: Float64 = -0.5
    comptime BIAS: Float64 = 0.7

    var y = x1*W1 + x2*W2 + BIAS
    print(t"y_NAND: {y.data}")
    return y.le(0)

def OR(x1: Matrix, x2:Matrix) -> Matrix:
    comptime W1: Float64 = 0.5
    comptime W2: Float64 = 0.5
    comptime BIAS: Float64 = -0.2

    var y = x1*W1 + x2*W2 + BIAS
    print(t"y_OR: {y.data}")
    return y.le(0)

def XOR(x1: Matrix, x2: Matrix) -> Matrix:
    var m1 = NAND(x1, x2)
    var m2 = OR(x1, x2)

    var y = AND(m1, m2)

    return y^

def main() raises:
    var x1 = Matrix([[1, 0], [0, 0], [1, 0]])
    var x2 = Matrix([[1, 1], [1, 0], [0, 0]])

    print(t"x1: {x1.data}, x2: {x2.data}")
    print(t"----------------")
    print(t"NAND: {NAND(x1, x2).data}, OR: {OR(x1, x2).data}, XOR: {XOR(x1, x2).data}")