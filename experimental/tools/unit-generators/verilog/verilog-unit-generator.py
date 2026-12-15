import argparse
import ast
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


generators = Generators()
generators.add("handshake", "addi")
generators.add("handshake", "andi")
generators.add("handshake", "ori")
generators.add("handshake", "xori")
generators.add("handshake", "muli")
generators.add("handshake", "shli")
generators.add("handshake", "shrui")
generators.add("handshake", "shrsi")
generators.add("handshake", "subi")
generators.add("handshake", "cmpi")
generators.add("handshake", "extui")
generators.add("handshake", "extsi")
generators.add("handshake", "trunci")
generators.add("handshake", "noti")
generators.add("handshake", "sink")
generators.add("handshake", "join")
generators.add("handshake", "constant")
generators.add("handshake", "select")
generators.add("handshake", "ndwire")
generators.add("handshake", "fork")
generators.add("handshake", "lazy_fork")
generators.add("handshake", "mux")
generators.add("handshake", "br")
generators.add("handshake", "cond_br")
generators.add("handshake", "source")
generators.add("handshake", "control_merge")
generators.add("handshake", "first")
generators.add("handshake", "priority")
generators.add("handshake", "race")
generators.add("handshake", "commit")
generators.add("handshake", "stand_in")
generators.add("handshake", "merge")
generators.add("handshake", "load")
generators.add("handshake", "store")
generators.add("handshake", "mem_controller")
generators.add("handshake", "buffer")
generators.add("handshake", "ready_remover")
generators.add("handshake", "valid_merger")
generators.add("handshake", "split")
generators.add("handshake", "concat")
generators.add("handshake", "init")
generators.add("handshake", "queue")
generators.add("handshake", "view_queue")
generators.add("handshake", "state_store")
generators.add("handshake", "ram")
generators.add("handshake", "fptosi")
generators.add("handshake", "sitofp")
generators.add("handshake", "uitofp")
generators.add("handshake", "extf")
generators.add("handshake", "negf")
generators.add("handshake", "addf")
generators.add("handshake", "subf")
generators.add("handshake", "mulf")
generators.add("handshake", "divf")
generators.add("handshake", "cmpf")
generators.add("support", "mem_to_bram")
generators.add("support", "kill_or")


def parse_parameters(param_list):
    try:
        param_dict = {}
        if param_list is not None:
            for pair in param_list:
                # On the first "=": a value may hold one.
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
    HandshakeToHW gives it ("a,b,c,"); a command line cannot carry a large
    memory's content. As the VHDL generator reads it."""
    if "values_json" not in parameters:
        return parameters
    import json
    with open(parameters["values_json"]) as f:
        unit = json.load(f)
    text = unit["INITIAL_VALUES"]
    return {("values" if key == "values_json" else key):
            (ast.literal_eval(f"({text})") if key == "values_json" else value)
            for key, value in parameters.items()}


def main():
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
    header = f"// {args.name} : {args.type}({parameters})\n\n `timescale 1ns/1ps\n"

    if args.type not in generators:
        raise ValueError(f"Module type {args.type} not found")

    generate_code = generators[args.type]

    with open(args.output, "w") as file:
        print(header + generate_code(args.name, parameters), file=file)


if __name__ == "__main__":
    main()
