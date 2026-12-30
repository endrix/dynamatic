add_executable(
  espresso-unit-tests
  EspressoTest.cpp
)
target_link_libraries(
  espresso-unit-tests
  PRIVATE
  DynamaticSupportEspresso
  GTest::gtest_main
)

enable_testing()

include(GoogleTest)
gtest_discover_tests(
  espresso-unit-tests
)

add_custom_target(
  run-espresso-tests
  COMMAND ${CMAKE_CTEST_COMMAND} -C $<CONFIG> --timeout 1500 --output-on-failure
  WORKING_DIRECTORY ${CMAKE_CURRENT_BINARY_DIR}
  COMMENT "Run the unit tests of the logic minimizer."
  VERBATIM
  USES_TERMINAL
  DEPENDS espresso-unit-tests
)
add_to_unit_testing(run-espresso-tests)
