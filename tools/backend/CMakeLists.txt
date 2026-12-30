# Banba needs CIRCT; its config dialect, which Handshake depends on, does not
if (DYNAMATIC_ENABLE_CIRCT)
  add_subdirectory(lsq-generator-banba)
endif()
add_subdirectory(rtl-cmpf-generator)
add_subdirectory(rtl-cmpi-generator)
add_subdirectory(rtl-constant-generator-verilog)
add_subdirectory(rtl-text-generator)
add_subdirectory(log2csv)
