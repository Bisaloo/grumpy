#include "grumpy.h"

#include "float16_conversion.h"

typedef struct {
  R_xlen_t length;
  int n_dims;
  R_xlen_t *coords;
  R_xlen_t *dims;
  R_xlen_t *strides;
  R_xlen_t offset;
} grumpy_dest_iter;

void grumpy_dest_iter_init(
    grumpy_dest_iter *iter,
    R_xlen_t length,
    SEXP dims,
    Rboolean c_order);
void grumpy_dest_iter_next(grumpy_dest_iter *iter);
R_xlen_t grumpy_dest_iter_offset(const grumpy_dest_iter *iter);

SEXP type_convert(
    SEXP input,
    SEXP what,
    SEXP _n_bytes,
    SEXP dims,
    SEXP _endian,
    SEXP _c_order);
SEXP type_convert_int(const void* raw_buffer, R_xlen_t buf_len, int type_len, const grumpy_dest_iter *dest);
SEXP type_convert_uint(const void* raw_buffer, R_xlen_t buf_len, int type_len, const grumpy_dest_iter *dest);
SEXP type_convert_float(const void* raw_buffer, R_xlen_t buf_len, int type_len, const grumpy_dest_iter *dest);
SEXP type_convert_bool(const void* raw_buffer, R_xlen_t buf_len, int type_len, const grumpy_dest_iter *dest);
SEXP type_convert_string(const char* raw_buffer, R_xlen_t buf_len, int type_len, const grumpy_dest_iter *dest);
SEXP type_convert_unicode(const char* raw_buffer, R_xlen_t buf_len, int type_len, SEXP _endian, const grumpy_dest_iter *dest);
