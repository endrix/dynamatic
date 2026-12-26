import argparse
import ast
import os
import sys

import importlib


class Generators():
    def __init__(self):
        self._data = {}

    def __getitem__(self, key):
        return self._data[key]

    def __contains__(self, key):
        return key in self._data

    def add(self, category, mod):
        imported = importlib.import_module(f"generators.{category}.{mod}")
        self._data[mod] = getattr(imported, f"generate_{mod}")


def parse_parameters(param_list):
    try:
        param_dict = {}
        if param_list is not None:
            for pair in param_list:
                # On the first "=": a value may hold one (values_json is a path).
                key, value = pair.split("=", 1)
                param_dict[key.strip()] = ast.literal_eval(value.strip())
        return param_dict
    except ValueError:
        raise ValueError(
            "Invalid parameter format. Use key=value key=value,...\n")


def values_from_json(parameters):
    """`values_json=<file>` in place of `values=(...)`: a memory's initial
    values from the parameters file export-rtl writes for the unit before it
    runs the generator (the RTL config's `use-json-config`), INITIAL_VALUES as
    HandshakeToHW gives it ("a,b,c,"), read as `values="($INITIAL_VALUES)"`
    was. A command line cannot carry a large memory's content: Linux takes at
    most 128 KiB in one argument, and a 147,456-word memory's zeros alone are
    295 KB, so the shell never started the generator (std::system's status
    32512, the shell's 127). The entry takes the place `values` had, so the
    unit, its header included, is the one the inline values gave.

    The same file gives the RAM's STORED_BEFORE_LOAD, which HandshakeToHW
    sets only on a memory the front end says is stored before it is loaded,
    as `stored_before_load`. From the file and not the command line: the
    header prints every parameter the unit was generated with, so one on
    the RAM's command line would be in every RAM's header, and a memory that
    does not say would no longer be generated as it was."""
    if "values_json" not in parameters:
        return parameters
    import json
    with open(parameters["values_json"]) as f:
        unit = json.load(f)
    text = unit["INITIAL_VALUES"]
    parameters = {("values" if key == "values_json" else key):
                  (ast.literal_eval(f"({text})") if key == "values_json" else value)
                  for key, value in parameters.items()}
    if "STORED_BEFORE_LOAD" in unit:
        parameters["stored_before_load"] = unit["STORED_BEFORE_LOAD"]
    return parameters


def main(generators):
    parser = argparse.ArgumentParser(description="VHDL Generator Script")
    parser.add_argument(
        "-n", "--name", required=True, help="Name of the generated module"
    )
    parser.add_argument("-o", "--output", required=True,
                        help="Name of the output file")
    parser.add_argument(
        "-t", "--type", required=True, help="Type of the generated module"
    )
    parser.add_argument(
        "-p",
        "--parameters",
        required=False,
        nargs="*",
        help="Set of parameters in key=value key=value format",
    )

    args = parser.parse_args()

    try:
        parameters = values_from_json(parse_parameters(args.parameters))
    except ValueError as e:
        sys.stderr.write(f"Error parsing parameters: {e}")
        sys.exit(1)

    # Printing parameters for diagnostic purposes
    header = f"-- {args.name} : {args.type}({parameters})\n\n"

    if args.type not in generators:
        raise ValueError(f"Module type {args.type} not found")

    generate_code = generators[args.type]

    # A generator returns the unit's code, or the code and companion files:
    # {path relative to the unit's directory: code}, a view of the same
    # entity for another tool (the RAM's SRAM synthesis view under sram/).
    code = generate_code(args.name, parameters)
    companions = {}
    if isinstance(code, tuple):
        code, companions = code

    with open(args.output, "w") as file:
        print(header + code, file=file)

    out_dir = os.path.dirname(os.path.abspath(args.output))
    for relative, text in companions.items():
        path = os.path.join(out_dir, relative)
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "w") as file:
            print(header + text, file=file)


if __name__ == "__main__":
    generators = Generators()
    generators.add("handshake", "absf")
    generators.add("handshake", "absi")
    generators.add("handshake", "bitreverse")
    generators.add("handshake", "addf")
    generators.add("handshake", "addi")
    generators.add("handshake", "andi")
    generators.add("handshake", "buffer")
    generators.add("handshake", "cmpi")
    generators.add("handshake", "cmpf")
    generators.add("handshake", "cond_br")
    generators.add("handshake", "br")
    generators.add("handshake", "constant")
    generators.add("handshake", "control_merge")
    generators.add("handshake", "divf")
    generators.add("handshake", "divsi")
    generators.add("handshake", "divui")
    generators.add("handshake", "negf")
    generators.add("handshake", "extsi")
    generators.add("handshake", "extf")
    generators.add("handshake", "first")
    generators.add("handshake", "priority")
    generators.add("handshake", "race")
    generators.add("handshake", "commit")
    generators.add("handshake", "stand_in")
    generators.add("handshake", "fork")
    generators.add("handshake", "lazy_fork")
    generators.add("handshake", "load")
    generators.add("handshake", "maximumf")
    generators.add("handshake", "minimumf")
    generators.add("handshake", "mem_controller")
    generators.add("handshake", "merge")
    generators.add("handshake", "mulf")
    generators.add("handshake", "muli")
    generators.add("handshake", "mux")
    generators.add("handshake", "ndwire")
    generators.add("handshake", "ori")
    generators.add("handshake", "xori")
    generators.add("handshake", "noti")
    generators.add("handshake", "select")
    generators.add("handshake", "sink")
    generators.add("handshake", "source")
    generators.add("handshake", "store")
    generators.add("handshake", "subf")
    generators.add("handshake", "subi")
    generators.add("handshake", "trunci")
    generators.add("handshake", "truncf")
    generators.add("handshake.speculation", "spec_commit")
    generators.add("handshake.speculation", "spec_save_commit")
    generators.add("handshake.speculation", "speculating_branch")
    generators.add("handshake.speculation", "speculator")
    generators.add("handshake.speculation", "non_spec")
    generators.add("support", "mem_to_bram")
    generators.add("support", "kill_or")
    generators.add("handshake", "extui")
    generators.add("handshake", "shli")
    generators.add("handshake", "shrsi")
    generators.add("handshake", "shrui")
    generators.add("handshake", "blocker")
    generators.add("handshake", "bundle")
    generators.add("handshake", "queue")
    generators.add("handshake", "view_queue")
    generators.add("handshake", "state_store")
    generators.add("handshake", "watched_merge")
    generators.add("handshake", "split")
    generators.add("handshake", "concat")
    generators.add("handshake", "unbundle")
    generators.add("handshake", "uitofp")
    generators.add("handshake", "sitofp")
    generators.add("handshake", "maxsi")
    generators.add("handshake", "maxui")
    generators.add("handshake", "minsi")
    generators.add("handshake", "minui")
    generators.add("handshake", "fptosi")
    generators.add("handshake", "ready_remover")
    generators.add("handshake", "valid_merger")
    generators.add("handshake", "top_join")
    generators.add("handshake", "remsi")
    generators.add("handshake", "remui")
    generators.add("handshake", "ram")
    generators.add("handshake", "sharing_wrapper")
    generators.add("handshake", "init")
    generators.add("handshake", "ii_monitor")
    # arith on raw wires (the logic between an unbundle and a bundle) is not
    # generated: one generic entity per operation, data/vhdl/arith/raw.

    main(generators)
