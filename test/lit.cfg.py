# -*- Python -*-

import os
import platform
import shutil
import subprocess

import lit.formats
import lit.util

from lit.llvm import llvm_config
from lit.llvm.subst import ToolSubst

# Configuration file for the 'lit' test runner.

# name: The name of this test suite.
config.name = "Dynamatic"

# Run the RUN lines with an external shell (i.e., bash): the tests that analyse
# and simulate what the unit generators write loop over their parameters, which
# lit's internal shell cannot do. lit deprecates the external shell as of LLVM
# 23 and removes it in LLVM 24, so these tests must be rewritten before then.
config.test_format = lit.formats.ShTest(not llvm_config.use_lit_shell)

# suffixes: A list of file extensions to treat as test files.
config.suffixes = [".mlir", ".ll"]

# test_source_root: The root path where tests are located.
config.test_source_root = os.path.dirname(__file__)

# test_exec_root: The root path where tests should be run.
config.test_exec_root = os.path.join(config.dynamatic_obj_root, "test")

config.substitutions.append(("%PATH%", config.environment["PATH"]))
config.substitutions.append(("%shlibext", config.llvm_shlib_ext))
config.substitutions.append(("%shlibdir", config.dynamatic_shlib_dir))
config.substitutions.append(("%dynamatic_src_root", config.dynamatic_src_root))

llvm_config.with_system_environment(["HOME", "INCLUDE", "LIB", "TMP", "TEMP"])

# On macOS the C library's headers live in the SDK. Our clang and libclang only
# find it through SDKROOT; without it, translate-llvm-to-std fails to include
# <stdint.h> and silently reads a uint8_t argument as an int.
if platform.system() == "Darwin":
    sdkroot = os.environ.get("SDKROOT") or subprocess.run(
        ["xcrun", "--show-sdk-path"], capture_output=True, text=True, check=False
    ).stdout.strip()
    if sdkroot:
        config.environment["SDKROOT"] = sdkroot

llvm_config.use_default_substitutions()

# excludes: A list of directories to exclude from the testsuite.
config.excludes = ["CMakeLists.txt", "README.md"]

# The cbc-backed MILP placers: the build must have them and the solver must be
# on PATH, since the pass runs the `cbc` executable.
if getattr(config, "enable_cbc", False) and shutil.which("cbc"):
    config.available_features.add("cbc")
# Banba's LSQ generator, which is only built when CIRCT is available. A test
# that runs it needs `REQUIRES: circt`.
if getattr(config, "enable_circt", False):
    config.available_features.add("circt")
# GHDL, for the tests that analyse and elaborate the VHDL a generator writes.
# A GHDL installed outside its configured prefix needs GHDL_PREFIX.
if shutil.which("ghdl"):
    config.available_features.add("ghdl")
    if "GHDL_PREFIX" in os.environ:
        config.environment["GHDL_PREFIX"] = os.environ["GHDL_PREFIX"]
# NuSMV, for the tests that model-check what the SMV generators write.
if shutil.which("NuSMV"):
    config.available_features.add("nusmv")
# Icarus Verilog, for the tests that simulate what the Verilog generators write.
if shutil.which("iverilog") and shutil.which("vvp"):
    config.available_features.add("iverilog")
# Yosys and Verilator, for the tests that read what the Verilog export writes
# as the flows downstream do (yosys' read_verilog -sv, Verilator's lint).
if shutil.which("yosys"):
    config.available_features.add("yosys")
if shutil.which("verilator"):
    config.available_features.add("verilator")

# Tweak the PATH to include the tools dir.
llvm_config.with_environment("PATH", config.llvm_tools_dir, append_path=True)

# The generators of the RTL configurations call `python`: use the virtual
# environment that CMake creates, as write-hdl.sh does, rather than whatever
# `python` the environment has (if any).
llvm_config.with_environment(
    "PATH", os.path.join(config.dynamatic_obj_root, "python3-venv", "bin"),
    append_path=True)

tool_dirs = [config.dynamatic_tools_dir,
             config.mlir_tools_dir, config.llvm_tools_dir]
tools = ["dynamatic-opt", "export-dot", "export-rtl", "hls-fuzzer", "hls-fuzzer-check-bitwidth",
         ToolSubst("%source-rewriter",
                   command=f"cp %s %t.c && {config.dynamatic_tools_dir}/source-rewriter %t.c --"),
         ToolSubst("%export-vhdl",
                   command=f"rm -rf %t; mkdir %t; {config.dynamatic_tools_dir}/export-rtl %s %t {config.dynamatic_src_root}/data/rtl-config-vhdl.json --dynamatic-path {config.dynamatic_src_root} --hdl vhdl"),
         ToolSubst("%export-verilog",
                   command=f"rm -rf %t; mkdir %t; {config.dynamatic_tools_dir}/export-rtl %s %t {config.dynamatic_src_root}/data/rtl-config-verilog.json --dynamatic-path {config.dynamatic_src_root} --hdl verilog"),
         ToolSubst("%export-smv",
                   command=f"rm -rf %t; mkdir %t; {config.dynamatic_tools_dir}/export-rtl %s %t {config.dynamatic_src_root}/data/rtl-config-smv.json --dynamatic-path {config.dynamatic_src_root} --hdl smv"),
         ToolSubst("%translate-llvm-to-std",
                   command=f"{config.llvm_tools_dir}/split-file %s %t; {config.dynamatic_tools_dir}/translate-llvm-to-std %t/test.ll -csource %t/test.c -function-name=test --dynamatic-path {config.dynamatic_src_root}"),
         ToolSubst("%dyn-clang-pragmas",
                   command=f"{config.llvm_tools_dir}/clang "
                   f"-fplugin={config.dynamatic_shlib_dir}/DynPragmasPlugin{config.llvm_shlib_ext} "
                   f"-O2 -emit-llvm -S -o - 2>&1")]

llvm_config.add_tool_substitutions(tools, tool_dirs)
