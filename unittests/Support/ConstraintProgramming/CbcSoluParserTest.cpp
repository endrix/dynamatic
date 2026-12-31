#include "dynamatic/Support/ConstraintProgramming/ConstraintProgramming.h"
#include "llvm/ADT/SmallString.h"
#include "llvm/Support/FileSystem.h"
#include "llvm/Support/raw_ostream.h"
#include <gtest/gtest.h>

using namespace dynamatic;

namespace {

/// Parses `content` as a solution file written by Cbc.
detail::CbcSoluParser parse(llvm::StringRef content) {
  detail::CbcSoluParser parser;
  llvm::SmallString<128> path;
  int fd;
  if (llvm::sys::fs::createTemporaryFile("cbc_solution", "sol", fd, path)) {
    ADD_FAILURE() << "cannot create a temporary file";
    return parser;
  }
  llvm::raw_fd_ostream(fd, /*shouldClose=*/true) << content;
  EXPECT_TRUE(succeeded(parser.parseSolverOutput(path)));
  llvm::sys::fs::remove(path);
  return parser;
}

TEST(CbcSoluParserTest, optimal) {
  auto solution = parse("Optimal - objective value 25.00000000\n"
                        "      0 x                 8                   2\n"
                        "      2 z                 3                   3\n");
  EXPECT_EQ(solution.status, CPSolver::OPTIMAL);
  EXPECT_DOUBLE_EQ(solution.objectiveValue, 25);
  EXPECT_DOUBLE_EQ(solution.results["x"], 8);
}

TEST(CbcSoluParserTest, stoppedWithIntegerSolution) {
  auto solution = parse("Stopped on time - objective value -0.01540000\n"
                        "     40 bufNumSlots_addi0          1    -1e-05\n");
  EXPECT_EQ(solution.status, CPSolver::NONOPTIMAL);
  EXPECT_DOUBLE_EQ(solution.results["bufNumSlots_addi0"], 1);
}

// The values that Cbc writes in this case are those of the LP relaxation, e.g.,
// a fraction of a buffer slot
TEST(CbcSoluParserTest, stoppedWithoutIntegerSolution) {
  auto solution = parse("Stopped on time (no integer solution - continuous "
                        "used) - objective value -0.00281384\n"
                        "      7 bufNumSlots_addi0  0.0150917        -0\n");
  EXPECT_EQ(solution.status, CPSolver::NO_SOLUTION);
}

TEST(CbcSoluParserTest, infeasible) {
  auto solution = parse("Infeasible - objective value 1.00000000\n"
                        "      0 x                 1                  -0\n");
  EXPECT_EQ(solution.status, CPSolver::INFEASIBLE);
}

} // namespace
