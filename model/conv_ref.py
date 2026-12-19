def conv2d_valid_u8_s8(image, kernel):
    """Valid cross-correlation 16x16 UINT8 dengan kernel 3x3 signed INT8."""
    if len(image) != 16 * 16:
        raise ValueError("image harus berisi tepat 256 piksel")
    if len(kernel) != 3 * 3:
        raise ValueError("kernel harus berisi tepat 9 bobot")

    if any(not 0 <= p <= 255 for p in image):
        raise ValueError("setiap piksel harus berada pada rentang UINT8 (0..255)")
    if any(not -128 <= w <= 127 for w in kernel):
        raise ValueError("setiap bobot harus berada pada rentang signed INT8 (-128..127)")

    output = []
    for out_y in range(14):
        for out_x in range(14):
            acc = 0
            for ky in range(3):
                for kx in range(3):
                    pixel_index = (out_y + ky) * 16 + (out_x + kx)
                    weight_index = ky * 3 + kx
                    acc += image[pixel_index] * kernel[weight_index]
            output.append(acc)

    return output


if __name__ == "__main__":
    image = [1] * 256
    kernel = [1] * 9
    result = conv2d_valid_u8_s8(image, kernel)

    assert len(result) == 196
    assert all(value == 9 for value in result)
    print("Golden model OK: 196 output, setiap nilai =", result[0])
