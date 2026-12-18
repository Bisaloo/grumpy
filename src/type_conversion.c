// Initially copied from Huber-group-EMBL/Rarr@fbfce784152799957d97783e02383c53dfafee57
#include "type_conversion.h"
#include <R_ext/Riconv.h>
#include <float.h>
#define R_DBL_EXACT_INT_MAX ((double)(1LL << DBL_MANT_DIG))  /* 2^53 */

void grumpy_dest_iter_init(
    grumpy_dest_iter *iter,
    R_xlen_t length,
    SEXP dims,
    Rboolean c_order) {
  iter->length = length;
  iter->n_dims = c_order ? XLENGTH(dims) : 0;
  iter->coords = NULL;
  iter->dims = NULL;
  iter->strides = NULL;
  iter->offset = 0;

  if (iter->n_dims == 0) return;

  iter->coords = (R_xlen_t *) R_alloc(iter->n_dims, sizeof(R_xlen_t));
  iter->dims = (R_xlen_t *) R_alloc(iter->n_dims, sizeof(R_xlen_t));
  iter->strides = (R_xlen_t *) R_alloc(iter->n_dims, sizeof(R_xlen_t));

  R_xlen_t stride = 1;
  for (int j = 0; j < iter->n_dims; j++) {
    double dim = TYPEOF(dims) == REALSXP ? REAL(dims)[j] : (double) INTEGER(dims)[j];
    if (dim < 0 || dim > R_XLEN_T_MAX || dim != floor(dim)) {
      Rf_error("invalid array dimensions");
    }
    iter->coords[j] = 0;
    iter->dims[j] = (R_xlen_t) dim;
    iter->strides[j] = stride;
    if (iter->dims[j] > 0 && stride > R_XLEN_T_MAX / iter->dims[j]) {
      Rf_error("array dimensions are too large");
    }
    stride *= iter->dims[j];
  }

  if (stride != length) {
    Rf_error("array dimensions do not match the number of elements");
  }
}

R_xlen_t grumpy_dest_iter_offset(const grumpy_dest_iter *iter) {
  return iter->offset;
}

void grumpy_dest_iter_next(grumpy_dest_iter *iter) {
  if (iter->n_dims == 0) {
    iter->offset++;
    return;
  }

  for (int j = iter->n_dims - 1; j >= 0; j--) {
    iter->coords[j]++;
    iter->offset += iter->strides[j];
    if (iter->coords[j] < iter->dims[j]) break;
    iter->coords[j] = 0;
    iter->offset -= iter->dims[j] * iter->strides[j];
  }
}

SEXP type_convert(
    SEXP input,
    SEXP what,
    SEXP _n_bytes,
    SEXP dims,
    SEXP _endian,
    SEXP _c_order) {
  const char *type = CHAR(STRING_ELT(what, 0));
  SEXP result;

  const int type_len = INTEGER(_n_bytes)[0];
  const R_xlen_t buf_len = xlength(input);
  const void* raw_buffer = RAW_RO(input);

  if (type_len <= 0  || buf_len % type_len != 0) {
    Rf_error("Invalid type length or buffer length not divisible by type length");
  }

  const R_xlen_t data_length = buf_len / type_len;
  grumpy_dest_iter dest;
  grumpy_dest_iter_init(&dest, data_length, dims, LOGICAL(_c_order)[0]);

  if (strcmp(type, "float") == 0)
    result = type_convert_float(raw_buffer, buf_len, type_len, &dest);
  else if (strcmp(type, "int") == 0)
    result = type_convert_int(raw_buffer, buf_len, type_len, &dest);
  else if (strcmp(type, "uint") == 0)
    result = type_convert_uint(raw_buffer, buf_len, type_len, &dest);
  else if (strcmp(type, "bool") == 0)
    result = type_convert_bool(raw_buffer, buf_len, type_len, &dest);
  else if (strcmp(type, "string") == 0)
    result = type_convert_string((const char*)raw_buffer, buf_len, type_len, &dest);
  else if (strcmp(type, "unicode") == 0)
    result = type_convert_unicode((const char*)raw_buffer, buf_len, type_len, _endian, &dest);
  else
    error("Unsupported data type: %s", type);

  PROTECT(result);
  if (!isNull(dims) && xlength(dims) > 0) {
    Rf_dimgets(result, dims);
  }
  UNPROTECT(1);

  return result;
}

SEXP type_convert_int(const void* raw_buffer, R_xlen_t buf_len, int type_len, const grumpy_dest_iter *dest) {

  SEXP data;
  const R_xlen_t data_length = buf_len / type_len;
  R_xlen_t i;
  grumpy_dest_iter iter = *dest;

  if (type_len == 1) {
    data = PROTECT(allocVector(INTSXP, data_length));
    int *p_data = INTEGER(data);
    for (i = 0; i < data_length; i++) {
      p_data[grumpy_dest_iter_offset(&iter)] = ((const int8_t *)raw_buffer)[i];
      grumpy_dest_iter_next(&iter);
    }
  } else if (type_len == 2) {
    data = PROTECT(allocVector(INTSXP, data_length));
    int *p_data = INTEGER(data);
    for (i = 0; i < data_length; i++) {
      p_data[grumpy_dest_iter_offset(&iter)] = ((const int16_t *)raw_buffer)[i];
      grumpy_dest_iter_next(&iter);
    }
  } else if (type_len == 4) {
    data = PROTECT(allocVector(INTSXP, data_length));
    int *p_data = INTEGER(data);
    if (dest->n_dims == 0) {
      memcpy(p_data, raw_buffer, buf_len);
    } else {
      const int32_t *input = (const int32_t *) raw_buffer;
      for (i = 0; i < data_length; i++) {
        p_data[grumpy_dest_iter_offset(&iter)] = input[i];
        grumpy_dest_iter_next(&iter);
      }
    }
    UNPROTECT(1);
    return(data);
  } else if (type_len == 8) {
    bool out_of_range = false;
    for (i = 0; i < data_length; i++) {
      if (((const int64_t *)raw_buffer)[i] > INT_MAX || ((const int64_t *)raw_buffer)[i] < INT_MIN) {
        out_of_range = true;
        break;
      }
    }
    if (out_of_range) {
      data = PROTECT(allocVector(REALSXP, data_length));
      double *p_data = REAL(data);
      for (i = 0; i < data_length; i++) {
        p_data[grumpy_dest_iter_offset(&iter)] = (double)((const int64_t *)raw_buffer)[i];
        grumpy_dest_iter_next(&iter);
      }
    } else {
      data = PROTECT(allocVector(INTSXP, data_length));
      int *p_data = INTEGER(data);
      for (i = 0; i < data_length; i++) {
        p_data[grumpy_dest_iter_offset(&iter)] = ((const int64_t *)raw_buffer)[i];
        grumpy_dest_iter_next(&iter);
      }
    }
  } else {
    Rf_error("%d byte signed integer values are not currently supported\n", type_len);
  }
  UNPROTECT(1);
  return(data);
}

SEXP type_convert_uint(const void* raw_buffer, R_xlen_t buf_len, int type_len, const grumpy_dest_iter *dest) {

  SEXP data;
  const R_xlen_t data_length = buf_len / type_len;
  R_xlen_t i;
  grumpy_dest_iter iter = *dest;

  if (type_len == 1) {
    data = PROTECT(allocVector(INTSXP, data_length));
    int *p_data = INTEGER(data);
    for (i = 0; i < data_length; i++) {
      p_data[grumpy_dest_iter_offset(&iter)] = ((const uint8_t *)raw_buffer)[i];
      grumpy_dest_iter_next(&iter);
    }
    UNPROTECT(1);
    return(data);
  } else if (type_len == 2) {
    data = PROTECT(allocVector(INTSXP, data_length));
    int *p_data = INTEGER(data);
    for (i = 0; i < data_length; i++) {
      p_data[grumpy_dest_iter_offset(&iter)] = ((const uint16_t *)raw_buffer)[i];
      grumpy_dest_iter_next(&iter);
    }
  } else if (type_len == 4) {
    bool out_of_range = false;
    for (i = 0; i < data_length; i++) {
      if (((const uint32_t *)raw_buffer)[i] > INT_MAX) {
        out_of_range = true;
        break;
      }
    }
    if (out_of_range) {
      // We follow base R's convention of converting out-of-range integers to double silently
      data = PROTECT(allocVector(REALSXP, data_length));
      double *p_data = REAL(data);
      for (i = 0; i < data_length; i++) {
        p_data[grumpy_dest_iter_offset(&iter)] = (double)((const uint32_t *)raw_buffer)[i];
        grumpy_dest_iter_next(&iter);
      }
    } else {
      data = PROTECT(allocVector(INTSXP, data_length));
      int *p_data = INTEGER(data);
      for (i = 0; i < data_length; i++) {
        p_data[grumpy_dest_iter_offset(&iter)] = ((const uint32_t *)raw_buffer)[i];
        grumpy_dest_iter_next(&iter);
      }
    }
  } else if (type_len == 8) {
    bool out_of_range = false;
    for (i = 0; i < data_length; i++) {
      if (((const uint64_t *)raw_buffer)[i] > INT_MAX) {
        out_of_range = true;
        break;
      }
    }
    if (out_of_range) {
      data = PROTECT(allocVector(REALSXP, data_length));
      double *p_data = REAL(data);
      for (i = 0; i < data_length; i++) {
        p_data[grumpy_dest_iter_offset(&iter)] = (double)((const uint64_t *)raw_buffer)[i];
        grumpy_dest_iter_next(&iter);
      }
      int n_inexact = 0;
      for (i = 0; i < data_length; i++) {
        if (p_data[i] > R_DBL_EXACT_INT_MAX) {
          n_inexact++;
        }
      }
      if (n_inexact > 0) {
        Rf_warning("%i values exceed 2^53 and may not be represented exactly as doubles", n_inexact);
      }
    } else {
      data = PROTECT(allocVector(INTSXP, data_length));
      int *p_data = INTEGER(data);
      for (i = 0; i < data_length; i++) {
        p_data[grumpy_dest_iter_offset(&iter)] = ((const uint64_t *)raw_buffer)[i];
        grumpy_dest_iter_next(&iter);
      }
    }
  } else {
    Rf_error("%d byte unsigned integer values are not currently supported\n", type_len);
  }

  UNPROTECT(1);
  return(data);
}

SEXP type_convert_float(const void* raw_buffer, R_xlen_t buf_len, int type_len, const grumpy_dest_iter *dest) {

  double *p_data;
  SEXP data;
  const R_xlen_t data_length = buf_len / type_len;
  R_xlen_t i;
  grumpy_dest_iter iter = *dest;

  data = PROTECT(allocVector(REALSXP, data_length));
  p_data = REAL(data);

  if(type_len == 2) {
    const uint16_t *mock_buffer = (const uint16_t *)raw_buffer;
    for (i = 0; i < data_length; i++) {
      p_data[grumpy_dest_iter_offset(&iter)] = (double)float16_to_float64(mock_buffer[i]);
      grumpy_dest_iter_next(&iter);
    }
  } else if(type_len == 4) {
    for (i = 0; i < data_length; i++) {
      p_data[grumpy_dest_iter_offset(&iter)] = (double)((const float *)raw_buffer)[i];
      grumpy_dest_iter_next(&iter);
    }
  } else if (type_len == 8) {
    if (dest->n_dims == 0) {
      memcpy(p_data, raw_buffer, buf_len);
    } else {
      const double *input = (const double *) raw_buffer;
      for (i = 0; i < data_length; i++) {
        p_data[grumpy_dest_iter_offset(&iter)] = input[i];
        grumpy_dest_iter_next(&iter);
      }
    }
  } else {
    error("%d byte floating point values are not currently supported\n", type_len);
  }

  UNPROTECT(1);
  return(data);
}

SEXP type_convert_bool(const void* raw_buffer, R_xlen_t buf_len, int type_len, const grumpy_dest_iter *dest) {

  int *p_data;
  SEXP data;
  const R_xlen_t data_length = buf_len / type_len;
  R_xlen_t i;
  grumpy_dest_iter iter = *dest;

  data = PROTECT(allocVector(LGLSXP, data_length));
  p_data = LOGICAL(data);

  for (i = 0; i < data_length; i++) {
    p_data[grumpy_dest_iter_offset(&iter)] = ((const int8_t *)raw_buffer)[i];
    grumpy_dest_iter_next(&iter);
  }

  UNPROTECT(1);
  return(data);
}

SEXP type_convert_string(const char* raw_buffer, R_xlen_t buf_len, int type_len, const grumpy_dest_iter *dest) {

  const R_xlen_t data_length = buf_len / type_len;
  R_xlen_t i;
  SEXP data;
  grumpy_dest_iter iter = *dest;

  data = PROTECT(allocVector(STRSXP, data_length));

  R_xlen_t n_truncated = 0;

  for (i = 0; i < data_length; i++) {
    const char *field = raw_buffer + i * type_len;
    // Embedded NUL are valid in NumPy but truncated (with a warning) in R.
    // We do however accept strings that are shorter than type_len if the rest
    // of the buffer is padded with NULs.
    const char *nul = memchr(field, '\0', type_len);
    const size_t len = nul ? (size_t)(nul - field) : type_len;
    if (nul && len + 1 < type_len) {
      for (size_t j = len + 1; j < type_len; j++) {
        if (field[j] != '\0') {
          n_truncated++;
          break;
        }
      }
    }
    SET_STRING_ELT(data, grumpy_dest_iter_offset(&iter), mkCharLenCE(field, len, CE_NATIVE));
    grumpy_dest_iter_next(&iter);
  }

  if (n_truncated == 1) {
    Rf_warning("1 string contains embedded NUL bytes and was truncated at the first NUL");
  } else if (n_truncated > 1) {
    Rf_warning("%lld strings contain embedded NUL bytes and were truncated at the first NUL",
               (long long)n_truncated);
  }

  UNPROTECT(1);
  return(data);
}

SEXP type_convert_unicode(const char* raw_buffer, R_xlen_t buf_len, int type_len, SEXP _endian, const grumpy_dest_iter *dest) {

  // n_bytes is the total bytes per string element (num_codepoints * 4).
  // Bytes are passed as-is from the file; we select UTF-32LE or UTF-32BE
  // based on the file's endianness so no R-side byte-swapping is needed.
  const R_xlen_t data_length = buf_len / type_len;
  R_xlen_t i;
  SEXP data;
  grumpy_dest_iter iter = *dest;

  const char *endian = CHAR(STRING_ELT(_endian, 0));
  const char *utf32_enc = (strcmp(endian, "big") == 0) ? "UTF-32BE" : "UTF-32LE";

  // Worst case: 4 UTF-8 bytes per UTF-32 codepoint.
  char *utf8_buf = (char *)R_alloc(type_len + 1, 1);

  void *cd = Riconv_open("UTF-8", utf32_enc);
  if (cd == (void *)-1)
    error("Riconv_open failed: cannot convert UTF-32LE to UTF-8");

  data = PROTECT(allocVector(STRSXP, data_length));

  for (i = 0; i < data_length; i++) {
    const char *inbuf = raw_buffer + i * type_len;

    // Find the actual length: stop at the first null codepoint (4 zero bytes),
    // or at type_len if there is no null terminator.
    // This allows us to handle both fixed-length and null-terminated strings.
    size_t field_bytes = 0;
    while (field_bytes + 4 <= type_len) {
      uint32_t cp;
      memcpy(&cp, inbuf + field_bytes, 4);
      if (cp == 0) break;
      field_bytes += 4;
    }

    size_t inbytesleft = field_bytes;
    size_t outbytesleft = type_len; // safe upper bound
    char *outbuf = utf8_buf;

    Riconv(cd, &inbuf, &inbytesleft, &outbuf, &outbytesleft);
    *outbuf = '\0';

    SET_STRING_ELT(data, grumpy_dest_iter_offset(&iter), mkCharCE(utf8_buf, CE_UTF8));
    grumpy_dest_iter_next(&iter);
  }
  Riconv_close(cd);

  UNPROTECT(1);
  return(data);
}