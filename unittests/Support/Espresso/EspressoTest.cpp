#include <cstdlib>
#include <cstring>
#include <gtest/gtest.h>
#include <string>
#ifdef __APPLE__
#include <malloc/malloc.h>
#define malloc_usable_size malloc_size
#else
#include <malloc.h>
#endif

// The header's macros must not reach gtest's
#include "dynamatic/Support/Espresso/main.h"

// The parity of seven variables has 64 products, so many parentheses and line
// breaks: the equation has to fit in the memory it is written to.
TEST(EspressoTest, LongEquationFitsItsBuffer) {
  constexpr unsigned numVars = 7;
  std::string pla = ".i 7\n.o 1\n.ilb c10 c11 c12 c13 c14 c15 c16\n.ob f\n";
  for (unsigned row = 0; row < (1u << numVars); ++row) {
    unsigned parity = 0;
    for (unsigned var = 0; var < numVars; ++var) {
      unsigned bit = (row >> var) & 1;
      parity ^= bit;
      pla += bit ? "1 " : "0 ";
    }
    pla += parity ? "1\n" : "0\n";
  }
  char *equation = run_espresso(pla.data());
  EXPECT_GT(strlen(equation), 2048u);
  EXPECT_LT(strlen(equation), malloc_usable_size(equation));
  free(equation);
}
