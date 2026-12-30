set(LLVM_OPTIONAL_SOURCES
  MemDepAnalysis.cpp
  ArrayPartition.cpp
  GuardLoadStore.cpp
  CanonicalizeGEPs.cpp
)

# compile.sh and the tests name the plugins .so, on macOS too
set(LLVM_PLUGIN_EXT ".so")

if (DYNAMATIC_ENABLE_POLLY)
# Link to required LLVM and Polly libraries
add_llvm_pass_plugin(MemDepAnalysis
  MemDepAnalysis.cpp
  DEPENDS
  LLVMCore
  LLVMSupport
  LLVMAnalysis
  Polly

  MLIRIR
  MLIRSupport
)

# Link to required LLVM and Polly libraries
add_llvm_pass_plugin(ArrayPartition
  ArrayPartition.cpp
  GuardLoadStore.cpp
  DEPENDS
  LLVMCore
  LLVMSupport
  LLVMAnalysis
  Polly

  MLIRIR
  MLIRSupport
)
else()
# An LLVM without Polly: nothing to build, but other targets name these
add_custom_target(MemDepAnalysis)
add_custom_target(ArrayPartition)
endif()

# Link to required LLVM libraries
add_llvm_pass_plugin(GuardLoadStore
  GuardLoadStore.cpp
  DEPENDS
  LLVMCore
  LLVMSupport
  LLVMAnalysis

  MLIRIR
  MLIRSupport
)

# Link to required LLVM libraries
add_llvm_pass_plugin(CanonicalizeGEPs
  CanonicalizeGEPs.cpp
  DEPENDS
  LLVMCore
  LLVMSupport
  LLVMAnalysis
)
