# Pattern-based fast token delivery, kept for library users (StreamBlocks'
# esa-lower-action-bodies subclasses it). It registers no pass: the
# ftd-lower-cf-to-handshake pass is lib/Conversion/FtdCfToHandshake.
add_dynamatic_library(DynamaticExperimentalConversion
  FtdCfToHandshake.cpp

  LINK_LIBS PUBLIC
  DynamaticCfToHandshake
  DynamaticSupport
  DynamaticHandshake
  DynamaticExperimentalAnalysis
  DynamaticExperimentalSupport
  DynamaticExperimentalSupportBooleanLogic
  DynamaticSupportEspresso
  MLIRIR
  MLIRPass
  MLIRArithDialect
  MLIRControlFlowDialect
  MLIRFuncDialect
  MLIRSupport
  MLIRTransforms
  )
