from std.algorithm import vectorize
from matrix import Matrix

def read_be_int32(ptr: Pointer[UInt8, _], offset: Int) -> Int:
    return (
        (Int(ptr[unsafe_offset=offset]) << 24)
        | (Int(ptr[unsafe_offset=offset + 1]) << 16)
        | (Int(ptr[unsafe_offset=offset + 2]) << 8)
        | (Int(ptr[unsafe_offset=offset + 3]))
    )

def load_mnist_images(path: String) raises -> Matrix:
    var raw: List[UInt8]
    with open(path, "rb") as f:
        raw = f.read_bytes()

    var raw_ptr = raw.unsafe_ptr()
    var magic = read_be_int32(raw_ptr, 0)
    if magic != 2051:
        raise Error("Invalid image file magic number: " + String(magic))

    var num_images = read_be_int32(raw_ptr, 4)
    var rows = read_be_int32(raw_ptr, 8)
    var cols = read_be_int32(raw_ptr, 12)
    var image_size = rows * cols
    var total_pixels = num_images * image_size

    var out = Matrix(num_images, image_size, fill=0.0)
    var ptr_out = out.data.unsafe_ptr()
    var pixel_ptr = raw_ptr.unsafe_offset(16)
    var inv_255 = Float32(1.0/255.0)

    def convert[width: Int](i: Int) {imm}:
        var u8_vec = pixel_ptr.unsafe_load[width=width](i)
        var f32_vec = u8_vec.cast[DType.float32]() * inv_255
        ptr_out.unsafe_store[width=width](i, f32_vec)
    
    vectorize[out.simd_w](total_pixels, convert)
    return out^

def load_mnist_labels_onehot(path: String, num_classes:Int = 10)raises -> Matrix:
    var raw: List[UInt8]
    with open(path, "rb") as f:
        raw = f.read_bytes()

    var raw_ptr = raw.unsafe_ptr()
    var magic = read_be_int32(raw_ptr, 0)
    if magic != 2049:
        raise Error("Invalid label file magic number: " + String(magic))
    
    var num_labels = read_be_int32(raw_ptr, 4)
    var out = Matrix(num_labels, num_classes)
    var ptr_out = out.data.unsafe_ptr()

    var label_ptr = raw_ptr.unsafe_offset(8)
    for r in range(num_labels):
        var cls = Int(label_ptr[unsafe_offset=r])
        ptr_out[unsafe_offset=r * num_classes + cls] = 1.0
    
    return out^
