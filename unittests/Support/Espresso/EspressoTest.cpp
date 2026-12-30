#include <algorithm>
#include <bitset>
#include <gtest/gtest.h>
#include <string>

// Included last, as the macros of Espresso conflict with the other headers
#include "dynamatic/Support/Espresso/main.h"

/// The parity of n variables cannot be simplified: the equation has 2^(n-1)
/// terms of n literals, i.e., more characters than the initial buffer has.
TEST(EspressoTest, longEquation) {
  constexpr unsigned numVars = 8;
  std::string input = ".i 8\n.o 1\n.ilb a b c d e f g h\n.ob out\n";
  for (unsigned row = 0; row < (1 << numVars); ++row) {
    std::bitset<numVars> bits(row);
    input += bits.to_string() + (bits.count() % 2 ? " 1\n" : " 0\n");
  }

  std::string output = run_espresso(input.data());

  EXPECT_EQ(output.rfind("out = (", 0), 0u);
  EXPECT_EQ(std::count(output.begin(), output.end(), '('), 128);
  EXPECT_EQ(std::count(output.begin(), output.end(), ')'), 128);
  EXPECT_EQ(std::count(output.begin(), output.end(), '|'), 127);
  EXPECT_EQ(std::count(output.begin(), output.end(), '&'), 128 * 7);
  EXPECT_EQ(output.substr(output.size() - 3), ";\n\n");
}
