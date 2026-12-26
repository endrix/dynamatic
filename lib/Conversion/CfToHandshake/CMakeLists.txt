add_dynamatic_library(DynamaticCfToHandshake
  CfToHandshake.cpp
  # Pattern-based classes for library users; see the comment in the file.
  CfToHandshakePatterns.cpp

  DEPENDS
  DynamaticConversionPassIncGen

  LINK_LIBS PUBLIC
  DynamaticConversionUtils
  DynamaticSupport
  DynamaticHandshake
  DynamaticTransforms
  MLIRIR
  MLIRPass
  MLIRArithDialect
  MLIRControlFlowDialect
  MLIRFuncDialect
  MLIRLLVMDialect
  MLIRMathDialect
  MLIRMemRefDialect
  MLIRSupport
  MLIRTransforms
  MLIRTransformUtils
  MLIRAffineToStandard
  )
