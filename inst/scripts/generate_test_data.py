import io
import numpy as np
import struct
import zipfile

# Integer types
np.save("inst/extdata/test_int32.npy", np.arange(1, 13, dtype="int32"))
np.save("inst/extdata/test_int8.npy", np.array([-128, -100, -64, -32, -16, -8, -4, -2, -1, 0, 64, 127], dtype="int8"))
np.save("inst/extdata/test_int16.npy", np.array([-32768, -16384, -8192, -4096, -2048, -1024, -512, -256, -128, 0, 16383, 32767], dtype="int16"))
np.save("inst/extdata/test_int64.npy", np.arange(-5, 7, dtype="int64"))
np.save("inst/extdata/test_int64_overflowing.npy", np.array([-2**32, -2**31, -2**16, -2**8, 0, 1, 2**8, 2**16, 2**31, 2**32, 2**48, 2**63 - 1], dtype="int64"))

# Unsigned integer (stored as integer in R)
np.save("inst/extdata/test_uint8.npy", np.array([0, 10, 20, 50, 100, 128, 150, 175, 200, 210, 240, 255], dtype="uint8"))
np.save("inst/extdata/test_uint16.npy", np.array([0, 100, 1000, 5000, 10000, 20000, 32767, 40000, 50000, 55000, 60000, 65535], dtype="uint16"))
np.save("inst/extdata/test_uint32_overflowing.npy", np.array([0, 1, 10, 100, 1000, 10000, 100000, 1000000, 2**16, 2**24, 2**31, 2**32 - 1], dtype="uint32"))
np.save("inst/extdata/test_uint64_overflowing.npy", np.array([0, 1, 10, 100, 1000, 10000, 100000, 2**16, 2**32, 2**48, 2**63, 2**64 - 1], dtype="uint64"))

# Float types
np.save("inst/extdata/test_float16.npy", np.array([1.5, -2.5, 3.14, 0.0, -1.0, 100.0, -100.0, 0.001, 1000, -1000, 1.2345, -9.8765], dtype="float16"))
np.save("inst/extdata/test_float32.npy", np.array([1.5, -2.5, 3.14, 0.0, -1.0, 100.0, -100.0, 0.001, 1e6, -1e6, 1.23456, -9.87654], dtype="float32"))
np.save("inst/extdata/test_float64.npy", np.array([1.5, -2.5, 3.14, 0.0, -1.0, 100.0, -100.0, 0.001, 1e6, -1e6, 1.23456789, -9.87654321], dtype="float64"))

# Boolean
np.save("inst/extdata/test_bool.npy", np.array([True, False, True, True, False, False, True, False, True, True, False, True], dtype="bool"))

# Big-endian
np.save("inst/extdata/test_bigendian.npy", np.arange(1.0, 13.0, dtype=">f4"))

# 2-D array (C order)
np.save("inst/extdata/test_2d.npy", np.arange(12, dtype="int32").reshape(3, 4))

# 3-D array
np.save("inst/extdata/test_3d.npy", np.arange(24, dtype="int32").reshape(2, 3, 4))

# Fortran order (column-major)
np.save("inst/extdata/test_fortran.npy", np.asfortranarray(np.arange(12, dtype="int32").reshape(3, 4)))

# Single element
np.save("inst/extdata/test_single.npy", np.array([42.0], dtype="float32"))

# Scalar
np.save("inst/extdata/test_scalar.npy", np.float64(5.59))

# Empty array
np.save("inst/extdata/test_empty.npy", np.array([], dtype="float32"))

# String types (unicode and byte strings)
np.save("inst/extdata/test_str_unicode.npy", np.array(['¡Hola mundo!', 'Hej Världen!', 'Servus Woid!', 'Hei maailma!', 'Xin chào thế giới', 'Njatjeta Botë!', 'Γεια σου κόσμε!', 'こんにちは世界', '世界，你好！', 'Helló, világ!', 'Zdravo svete!', 'เฮลโลเวิลด์'], dtype="U20"))
np.save("inst/extdata/test_str_bytes.npy", np.array([b"foo", b"bar", b"baz", b"qux", b"hello", b"world", b"alpha", b"beta", b"gamma", b"delta", b"eps", b"zeta"], dtype="S5"))
np.save("inst/extdata/test_str_bytes_embedded_nul.npy", np.array([b"ab\x00cd"], dtype="S5"))
np.save("inst/extdata/test_str_singlefield.npy", np.array([(1,), (2,)], dtype=[("a", "<i4")]))
np.save(
    "inst/extdata/test_subarray.npy",
    np.array(
        [(1, [1.0, 2.0]), (2, [3.0, 4.0])],
        dtype=[("id", "<i4"), ("v", "<f8", (2,))],
    ),
)

# Structured array with nested structured field
inner_dtype = np.dtype([("x", "float64"), ("y", "float64")])
nested_dtype = np.dtype([("id", "int32"), ("coords", inner_dtype), ("label", "U5")])
nested_data = np.array(
    [
        (1, (0.0, 1.0), "A"),
        (2, (1.5, -1.5), "B"),
        (3, (-2.0, 3.0), "C"),
    ],
    dtype=nested_dtype,
)
np.save("inst/extdata/test_nested_structured.npy", nested_data)

# Structured array
dtype = np.dtype([("id", "int32"), ("value", "float64"), ("name", "U10")])
data = np.array([(1, 3.14, "Alice"), (2, 2.71, "Bob"), (3, 1.62, "Charlie"), (4, 0.0, "Dave"), (5, -1.0, "Eve"), (6, 2.0, "Frank"), (7, 33.12, "Grace"), (8, 13.9, "Hugo")], dtype=dtype).reshape((2, 4))
np.save("inst/extdata/test_structured.npy", data)

# NPZ archive (multiple arrays)
np.savez(
    "inst/extdata/test.npz",
    x=np.array([1, 2, 3], dtype="int32"),
    y=np.array([4.0, 5.0, 6.0], dtype="float64"),
)

# NPZ edge cases. See https://github.com/Bisaloo/grumpy/issues/39


def npy_bytes(array):
    buffer = io.BytesIO()
    np.save(buffer, array, allow_pickle=False)
    return buffer.getvalue()


np.savez("inst/extdata/test_npz_empty.npz")
with zipfile.ZipFile(
    "inst/extdata/test_npz_extra.npz", "w", compression=zipfile.ZIP_DEFLATED
) as archive:
    archive.writestr("x.npy", npy_bytes(np.arange(3, dtype="int32")))
    archive.writestr("README.txt", "hi")
payload = npy_bytes(np.arange(3, dtype="int32"))
for name in ["corrupt", "trailing_corrupt"]:
    contents = payload + b"extra" * (name == "trailing_corrupt")
    path = f"inst/extdata/test_npz_{name}.npz"
    with zipfile.ZipFile(path, "w") as archive:
        archive.writestr("x.npy", contents)
    with open(path, "r+b") as archive:
        data = archive.read()
        archive.seek(data.index(contents))
        archive.write(contents[:-1] + b"X")

with zipfile.ZipFile("inst/extdata/test_npz_invalid.npz", "w") as archive:
    archive.writestr("x.npy", payload)
    archive.writestr("notes.npy", b"this is not an npy")
with zipfile.ZipFile("inst/extdata/test_npz_duplicate.npz", "w") as archive:
    archive.writestr("x.npy", payload)
    archive.writestr("x.npy", npy_bytes(np.array([7, 8, 9], dtype="int32")))

# Large header (long structured dtype)
dt = np.dtype([("f%05d" % i, "<i4") for i in range(2500)])
np.save("inst/extdata/test_large_header.npy", np.zeros(2, dtype=dt))

# Truncated / corrupted file
np.save("inst/extdata/test_truncated.npy", np.arange(10, dtype="<f8"))
with open("inst/extdata/test_truncated.npy", "r+b") as f:
    f.truncate(f.seek(0, 2) - 3)


# Zero-length string dtypes. See https://github.com/Bisaloo/grumpy/issues/35
# np.save() cannot produce these: dtype="S0" is written as "|S1" and "<U0" as
# "<U1". They are therefore hand-written v1 headers with an empty payload.
# NumPy loads them as array([b''], dtype='|S0') and array([''], dtype='<U0').
def write_v1_empty_payload(path, descr, shape=(1,)):
    header = "{'descr': '%s', 'fortran_order': False, 'shape': %r, }" % (descr, shape)
    # Pad with spaces so the header is a multiple of 64 bytes, as NumPy does.
    unpadded = 6 + 2 + 2 + len(header) + 1
    header += " " * (-unpadded % 64) + "\n"
    with open(path, "wb") as f:
        f.write(b"\x93NUMPY")
        f.write(bytes([1, 0]))  # version 1.0
        f.write(len(header).to_bytes(2, "little"))
        f.write(header.encode())


write_v1_empty_payload("inst/extdata/test_str_bytes_zero_len.npy", "|S0")
write_v1_empty_payload("inst/extdata/test_str_unicode_zero_len.npy", "<U0")

# Malicious header test case
# See https://github.com/Bisaloo/grumpy/issues/33
h = "{'descr': '<f8', 'fortran_order': False, 'shape': (1,), 'x': pwned <<- 1, }"
h += " " * (64 - (10 + len(h) + 1) % 64) + "\n"
with open("inst/extdata/test_malicious_header.npy", "wb") as f:
    f.write(b"\x93NUMPY\x01\x00" + struct.pack("<H", len(h)) + h.encode()
            + np.float64(1).tobytes())

