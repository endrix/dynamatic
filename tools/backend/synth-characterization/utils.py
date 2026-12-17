import os
import re
from typing import List, Tuple, Dict
from pdk_backend import is_pdk, write_pdk_script

# Constants for the characterization process

NUM_CORES = 10  # Number of cores to use for parallel synthesis (if applicable)

# List of units to skip during characterization
# These units are either empty, unused, or characterized by other scripts
skipping_units = [
    # empty units
    "handshake.constant",
    "handshake.br",
    "handshake.source",
    "handshake.extsi",
    "handshake.extui",
    "handshake.trunci",
    "handshake.truncf",
    "handshake.sink",
    "handshake.store",
    "handshake.maximumf",
    "handshake.minimumf",
    "handshake.extf",
    # unused units
    "handshake.join",
    "handshake.sharing_wrapper",
    "handshake.ready_remover",
    "handshake.valid_merger",
    "handshake.ndwire",
    "handshake.mem_controller",
    "mem_to_bram",
    # units characterized by other scripts
    "handshake.lsq",
    "handshake.mulf",
    "handshake.negf",
    "handshake.addf",
    "handshake.cmpf",
    "handshake.divf",
    "handshake.subf",
    "handshake.not"]

# Units only a generator config (data/rtl-config-vhdl.json) has, which the
# timing models have no entry for yet; an entry for one is a change of its
# own, measured and checked against the designs that use the unit. Names
# outside `handshake.` (the `arith.` wires of a function body, the II
# monitor, the BRAM adaptor) are skipped too: the placer times their
# `handshake.` twins.
skipping_units_generated = [
    "handshake.absi",
    "handshake.blocker",
    "handshake.bundle",
    "handshake.init",
    "handshake.maxsi",
    "handshake.maxui",
    "handshake.minsi",
    "handshake.minui",
    "handshake.non_spec",
    "handshake.noti",
    "handshake.queue",
    "handshake.ram",
    "handshake.rigidifier",
    "handshake.spec_commit",
    "handshake.spec_save_commit",
    "handshake.speculating_branch",
    "handshake.speculator",
    "handshake.split",
    "handshake.concat",
    "handshake.unbundle",
    "handshake.watched_merge",
]

# Units outside `handshake.` that the lowering builds itself and that a
# timing model has an entry for, under the name the generator config gives
# them: `kill_or`, the OR of a kill domain's commits, which HandshakeToHW puts
# beside a domain that several commits stop. No op is timed by its entry; a
# consumer that times the domain's reset reads it by name.
lowering_units = [
    "kill_or",
]

# The units whose payload is also their condition, the zero-detect that
# decides: a `handshake.first` emits on the first non-zero input, a
# `handshake.priority` on a non-zero `hi`. Their valid out and their inputs'
# ready read the data, a path no other unit has (a mux's select, a branch's
# condition are ports of their own, "condition"); it is measured as the data
# into valid and ready and written as their CV and CR.
payload_condition_units = [
    "handshake.first",
    "handshake.priority",
    # its flags and tokens decide, through the candidates' terms
    "handshake.race",
]

# Of those, the units whose readies read no data: a race's input is ready
# when it has not given its round's token, or when the round completes (the
# other inputs' arrivals, from their valids, and the output's ready), whatever
# any payload is. Their data into ready is not measured, and their CR is 0:
# a path a timer finds there runs through cells the mapper shared between
# the decision and the readies, a false path (a race of four tokens at 64
# bits once gave 0.234 ns, through ORs ABC shared with the zero-detect).
ready_reads_no_data_units = [
    "handshake.race",
]

# Units Vivado's characterization skips and a standard-cell one does not: the
# dividers are pipelined (their port-to-port delays are zero and their
# latency comes from the reference), but their VHDL is self-contained and
# maps on any library, and the delay of one of their stages is the floor
# they put under the clock, which is what the stage report is for.
skipping_units_vivado = [
    "handshake.divsi",
    "handshake.divui",
]

# The implementations an RTL config selects with a parameter rather than with
# a file of its own, and which the timing model keys by name the way it keys
# the floating-point units (`handshake.addf.flopoco`): the sequential divider
# and the sequential multiplier
# (tools/unit-generators/vhdl/generators/handshake/{divui,muli}.py, chosen by
# `IMPL` and, for the multiplier, `STEP` multiplier bits a cycle). The units
# the input config lists under `handshake.divui` and `handshake.muli` are the
# pipelined ones, so a sequential unit is characterized as a unit of its own
# and written under its own key.
#
# Each entry is an RTL entry as the input config writes them, with three
# additions: `name` is the model key, `module-name` the VHDL entity, and
# `bitwidths` says the generator bakes the width into the RTL ($BITWIDTH in
# the command), so it is run once per width instead of the width being swept
# through a generic. `latency` is the unit's latency in cycles at a width,
# which the reference model cannot supply for a unit it does not list; the
# formula is the generator's.
VHDL_UNIT_GENERATOR = (
    "python $DYNAMATIC/tools/unit-generators/vhdl/vhdl-unit-generator.py"
    " -n $MODULE_NAME -o $OUTPUT_DIR/$MODULE_NAME.vhd")

impl_variants = [
    {
        # A quotient bit a cycle over one register set, at the widths of
        # parameters_ranges: no design divides more than 33 bits (see
        # narrow_units).
        "name": "handshake.divui.sequential",
        "module-name": "divui_sequential",
        "generator": (f"{VHDL_UNIT_GENERATOR} -t divui"
                      " -p bitwidth=$BITWIDTH latency=0 impl='\"sequential\"'"),
        "bitwidths": [1, 2, 4, 8, 16, 32, 64],
        "latency": lambda width: width + 1,
    },
    {
        # Four multiplier bits a cycle, so four rows of adders in the step.
        # A width below the step is not a unit the generator writes (the pass
        # that names the implementation clamps the step to the width), so the
        # sweep starts at the step. It ends at WIDE_WIDTHS' widest: the
        # multipliers of a design built for a cell library are these units,
        # and Gemmini's reach 262 bits.
        "name": "handshake.muli.sequential.4",
        "module-name": "muli_sequential_4",
        "generator": (f"{VHDL_UNIT_GENERATOR} -t muli"
                      " -p bitwidth=$BITWIDTH latency=0 impl='\"sequential\"'"
                      " step=4"),
        "bitwidths": [4, 8, 16, 32, 64, 128, 256, 512],
        "latency": lambda width: -(-width // 4) + 1,
    },
    {
        # Eight multiplier bits a cycle: the step the ledger's runs use, and
        # a cell library's default. The same widths as the step-4 unit.
        "name": "handshake.muli.sequential.8",
        "module-name": "muli_sequential_8",
        "generator": (f"{VHDL_UNIT_GENERATOR} -t muli"
                      " -p bitwidth=$BITWIDTH latency=0 impl='\"sequential\"'"
                      " step=8"),
        "bitwidths": [8, 16, 32, 64, 128, 256, 512],
        "latency": lambda width: -(-width // 8) + 1,
    },
]

# List of parameters and their ranges for characterization
# This is used to generate the top files for characterization
parameters_ranges = {
    "DATA_TYPE": [1, 2, 4, 8, 16, 32, 64],
    "SIZE": [2],
    # A buffer's depth. The delays this script measures are the buffer's
    # combinational paths, which do not depend on how many slots it holds.
    "NUM_SLOTS": [2],
    "SELECT_TYPE": [2],
    "INDEX_TYPE": [2],
    "ADDR_TYPE": [64],
    "PREDICATE": ["ne"]
}

# The widths past parameters_ranges' that a unit of a generator config
# (data/rtl-config-vhdl.json, a PDK's) is also characterized at. A design's
# datapath is wider than 64 bits: Gemmini's handshake IR, as StreamBlocks
# hands it to the buffer placer, adds at up to 259 bits, subtracts at 323,
# compares at 257 and multiplies at 262, and shifts and ORs at up to 1,152.
# TimingDatabase looks a width up at the smallest one at or above it and
# finds no data delay at all above the widest, so against a model that stops
# at 64 bits the buffer placer times a 128-bit adder as no delay.
#
# A point at one of these widths gives the unit its data delay there, its
# stage (the .stages.json report) and, for a sequential unit, its latency
# table's entry there. It does not enter the delays the model holds once
# for every width (valid, ready, VR, CV, CR, VC, VD): those are a unit's
# handshake, which fans out over the data at 512 bits (on ASAP7 SLVT a
# first's VD is 39 ps longer than at 64, a merge's 21), and a maximum over
# every width would charge that to every narrow unit too.
WIDE_WIDTHS = [128, 256, 512]

# The units of a generator config that stay at parameters_ranges' widths.
narrow_units = [
    # The data is a wire at every width, 0.0 measured up to 512 bits, so
    # the widest entry is a wider unit's delay: an eager or lazy fork's
    # outputs, and a branch's.
    "handshake.fork",
    "handshake.lazy_fork",
    "handshake.cond_br",
    # A commit's data is a wire too; its one gate, the kill, is one bit
    # whatever the width.
    "handshake.commit",
    # A float is 32 or 64 bits; absf, which clears the sign bit, is a wire
    # as well.
    "handshake.absf",
    "handshake.sitofp",
    "handshake.uitofp",
    "handshake.fptosi",
    # No design divides more than 33 bits (Gemmini's dividers are 16 and 17
    # bits, picorv32's 32, streamblocks' lanes' 32 and 33), and the
    # sequential divider, in impl_variants, stops at 64 too.
    "handshake.divsi",
    "handshake.divui",
    "handshake.remsi",
    "handshake.remui",
    # The pipelined multiplier: streamblocks lowers a muli to the
    # sequential one (impl_variants, which go wide) for a cell library unless
    # told otherwise, so no design built for one has this unit; its data
    # path is registered, 0.0 at every width.
    "handshake.muli",
]


# The units of a generator config whose ports carry no data: their generator
# takes no width, so they are written once per size, at one width.
dataless_units = [
    "kill_or",
]


def unit_widths(unit_name):
    """The data widths a unit of a generator config is characterized at."""
    if unit_name in dataless_units:
        return [1]
    widths = parameters_ranges["DATA_TYPE"]
    if unit_name in narrow_units:
        return widths
    return widths + WIDE_WIDTHS


# Function to write the TCL file for synthesis


def write_tcl(top_entity_name, hdl_files, tcl_file, sdc_file, map_rpt_to_ports):
    """
    Write the TCL file for synthesis based on the top file and HDL files.

    Args:
        top_entity_name (str): Name of the top entity.
        hdl_files (list): List of HDL files needed for synthesis.
        tcl_file (str): Path to the output TCL file.
        sdc_file (str): Path to the SDC file for constraints.
        map_rpt_to_ports (dict): Dictionary mapping report files to input and output ports. Expected format: {rpt_filename1: {"input_ports": [...], "output_ports": [...]}, ...}.
    """
    with open(tcl_file, 'w') as f:
        for hdl_file in hdl_files:
            f.write(f"read_vhdl -vhdl2008 {hdl_file}\n")
        f.write(f"read_xdc {sdc_file}\n")
        f.write("synth_design -top tb -part xc7k160tfbg484-2 -no_iobuf -mode out_of_context\n")
        f.write("opt_design\n")
        f.write("place_design\n")
        f.write("phys_opt_design\n")
        f.write("route_design\n")
        f.write("phys_opt_design\n")
        for rpt_timing, ports_info in map_rpt_to_ports.items():
            input_ports = ports_info["input_ports"]
            output_ports = ports_info["output_ports"]
            for iport in input_ports:
                if "clk" in iport or "clock" in iport or "rst" in iport or "reset" in iport:
                    continue  # Skip clock and reset ports
                for oport in output_ports:
                    f.write(f"report_timing -from [get_ports {iport}] -to [get_ports {oport}] >> {rpt_timing}\n")


# Class to hold VHDL interface information
# This class is used to store the generics and ports of a VHDL entity.
class VhdlInterfaceInfo:
    """
    Class to hold VHDL interface information.
    This class is used to store the generics and ports of a VHDL entity.
    """
    generics: List[str]  # List of generics in the VHDL entity
    ports: List[str]     # List of ports in the VHDL entity
    ins_per_type: Dict[str, str]  # Dictionary of input ports with their types
    outs_per_type: Dict[str, str]  # Dictionary of output ports with their types

    def __init__(self, generics: List[str], ports: List[str]):
        self.generics = generics
        self.ports = ports
        ins, outs = self.extract_ins_outs()
        self.ins_per_type = self.categorize_ports(ins)
        self.outs_per_type = self.categorize_ports(outs)

    def __repr__(self):
        return f"VhdlInterfaceInfo(generics={self.generics}, ports={self.ports})"

    def extract_ins_outs(self) -> Tuple[List[str], List[str]]:
        """
        Extract input and output ports from the VHDL interface.

        Returns:
            Tuple[List[str], List[str]]: A tuple containing two lists:
                - List of input ports
                - List of output ports
        """
        ins = [port.split(":")[0].strip() for port in self.ports if "in" in port and not "data_array" in port]
        # Add 2d data_array ports to ins
        ins.extend(add_2d_ports(self.ports, "in"))
        outs = [port.split(":")[0].strip() for port in self.ports if "out" in port and not "data_array" in port]
        # Add 2d data_array ports to outs
        outs.extend(add_2d_ports(self.ports, "out"))
        return ins, outs

    def categorize_ports(self, ports: List[str]) -> Dict[str, str]:
        """
        Categorize ports based on their types.

        Args:
            ports (List[str]): List of ports to categorize.

        Returns:
            Dict[str, str]: Dictionary with port names as keys and their types as values.
        """
        categorized_ports = {}
        for port in ports:
            if "_valid" in port:
                categorized_ports[port] = "valid"
            elif "_ready" in port:
                categorized_ports[port] = "ready"
            elif "condition" in port or "index" in port:
                categorized_ports[port] = "condition"
            elif port == "kill":
                # A commit's transfer out (`handshake.commit`), or the kills
                # in of a unit a commit stops that is not reset by them (a
                # stand-in, a drop-counting load): one bit a commit, neither
                # data nor a handshake.
                categorized_ports[port] = "kill"
            elif port in ("hi", "lo"):
                # `handshake.priority`'s two inputs
                categorized_ports[port] = "data"
            elif port.startswith("tokens") or port.startswith("flags"):
                # `handshake.race`'s inputs: a flag is a one-bit payload
                categorized_ports[port] = "data"
            elif re.fullmatch(r"(cview|val\d*|set\d*|next\d*)", port):
                # The payloads of an elastic round's state and its view
                # queues: a queue's answer to an ask (`cview`), a state
                # store's answer to one (`val<i>`), and a write port's value
                # and its next FSM state (`set<j>`, `next<k>`). Their
                # handshakes (`cask`, `ask<i>`, `go<p>`, `ack<p>`,
                # `take<i>`, `took<i>`) are `_valid`/`_ready` and are
                # classified above. Anchored, not a substring: `reset`
                # holds `set`, and a control signal is not data.
                categorized_ports[port] = "data"
            elif "lhs" in port or "rhs" in port or "trueValue" in port or "falseValue" in port or "ins" in port or "data" in port or "addrIn" in port:
                categorized_ports[port] = "data"
            elif "result" in port or "outs" in port or "trueOut" in port or "falseOut" in port or "addrOut" in port or "dataOut" in port:
                categorized_ports[port] = "data"
            elif "clk" in port or "clock" in port or "rst" in port or "reset" in port:
                categorized_ports[port] = "control_signal"
            else:
                assert False, f"Unexpected port type for port {port}. Please check the VHDL interface."
        return categorized_ports

    def get_input_ports(self) -> List[str]:
        """
        Get the input ports of the VHDL interface.

        Returns:
            List[str]: List of input ports.
        """
        return list(self.ins_per_type.keys())

    def get_input_ports_by_type(self, port_type: str) -> List[str]:
        """
        Get the input ports of a specific type from the VHDL interface.

        Args:
            port_type (str): Type of the input ports to retrieve (e.g., "valid", "ready", "data", "condition").

        Returns:
            List[str]: List of input ports of the specified type.
        """
        assert port_type in ["valid", "ready", "data", "condition", "kill"], f"Invalid port type: {port_type}. Valid types are 'valid', 'ready', 'data', 'condition', 'kill'."
        # Return ports that match the specified type
        return [port for port, ptype in self.ins_per_type.items() if ptype == port_type]

    def get_output_ports_by_type(self, port_type: str) -> List[str]:
        """
        Get the output ports of a specific type from the VHDL interface.

        Args:
            port_type (str): Type of the output ports to retrieve (e.g., "valid", "ready", "data", "condition").

        Returns:
            List[str]: List of output ports of the specified type.
        """
        assert port_type in ["valid", "ready", "data", "condition", "kill"], f"Invalid port type: {port_type}. Valid types are 'valid', 'ready', 'data', 'condition', 'kill'."
        # Return ports that match the specified type
        return [port for port, ptype in self.outs_per_type.items() if ptype == port_type]

    def get_output_ports(self) -> List[str]:
        """
        Get the output ports of the VHDL interface.

        Returns:
            List[str]: List of output ports.
        """
        return list(self.outs_per_type.keys())

    def get_list_ports(self) -> List[str]:
        """
        Get the list of all ports (input and output) of the VHDL interface.

        Returns:
            List[str]: List of all ports.
        """
        return self.ports

    def get_list_generics(self) -> List[str]:
        """
        Get the list of generics of the VHDL interface.

        Returns:
            List[str]: List of generics.
        """
        return self.generics


def add_2d_ports(ports, direction):
    """
    Add 2D data_array ports to the list of ports based on the direction.

    Args:
        ports (list): List of ports to process.
        direction (str): Direction of the ports ('in' or 'out').
    Returns:
        list: List of 2D data_array ports.
    """

    result = []
    for port in ports:
        if direction in port and "data_array" in port:
            # `data_array (SIZE - 1 downto 0)(DATA_TYPE - 1 downto 0)`:
            # the VHDL writes the space, so the regex has to allow it.
            match = re.search(
                r'data_array\s*\((\w+)\s*-\s*1\s*downto\s*0\)', port)
            assert match, f"Could not find data_array port {port}."
            size_name = match.group(1)
            # The size: a number where a generator wrote the unit at its size
            # (`data_array(3 - 1 downto 0)`), otherwise a generic, at the one
            # value parameters_ranges gives it.
            if size_name.isdigit():
                size_value = int(size_name)
            else:
                size_value = parameters_ranges[size_name][0]
            for i in range(size_value):
                result.append(f"{port.split(':')[0].strip()}[{i}]")
    return result

# Class that contains all information for a single unit characterization


class UnitCharacterization:
    """
    Class to hold the characterization information for a single unit.
    This class is used to store the unit name, its VHDL interface information, and the parameters used for characterization.
    """
    unit_name: str  # Name of the unit being characterized
    top_entity_name: str  # Name of the top entity for this unit
    params: dict  # Dictionary of parameters used for characterization
    hdl_files: List[str]  # List to hold HDL files generated or copied for this unit
    map_signals_type_to_delay_rpt: dict  # Dictionary to hold delay reports for each signal
    vhdl_interface_info: VhdlInterfaceInfo  # VHDL interface information containing generics and ports
    unique_id: int  # Unique identifier for the characterization instance
    tcl_file: str  # Path to the last generated TCL file for synthesis

    # List of delay types to be characterized
    # Each tuple contains the input and output port types to be characterized in this exact order
    list_delay_types = [("data", "data"), ("valid", "valid"), ("ready", "ready"),
                        ("valid", "ready"), ("condition", "valid"), ("condition", "ready"),
                        ("valid", "condition"), ("valid", "data"),
                        # a commit's kill, the AND of its valid in and its
                        # ready out (the model's VK and RK); no other unit
                        # has a kill out
                        ("valid", "kill"), ("ready", "kill")]

    # The payload's zero-detect into valid and ready, for the units whose
    # payload is their condition (payload_condition_units); the model's CV
    # and CR.
    payload_condition_types = [("data", "valid"), ("data", "ready")]

    # The unit's registers, for a standard-cell backend: from them to each
    # class of output port (the outport delays) and from each class of input
    # port into them (the inport delays). A condition is a data channel (a
    # select, an index), and goes to the data delays.
    REGISTER = "register"
    register_delay_types = [(REGISTER, "data"), (REGISTER, "valid"), (REGISTER, "ready"),
                            (REGISTER, "condition"),
                            ("data", REGISTER), ("valid", REGISTER), ("ready", REGISTER),
                            ("condition", REGISTER),
                            # the kills a stand-in or a drop-counting load
                            # takes, into the registers they end a round in
                            ("kill", REGISTER)]

    def __init__(self, unit_name: str, top_entity_name: str, params: dict, hdl_files: List[str], vhdl_interface_info: VhdlInterfaceInfo, unique_id: int):
        """
        Initialize the UnitCharacterization object.

        Args:
            unit_name (str): Name of the unit being characterized.
            top_entity_name (str): Name of the top entity for this unit.
            params (dict): Dictionary of parameters used for characterization.
        """
        self.unit_name = unit_name
        self.top_entity_name = top_entity_name
        self.params = params
        self.hdl_files = hdl_files
        self.unique_id = unique_id
        self.vhdl_interface_info = vhdl_interface_info
        self.map_signals_type_to_delay_rpt = {}
        self.tcl_file = None
        self.clock_period = None  # ns, once generate_tcl has it

    def generate_tcl(self, tcl_dir: str, rpt_dir: str, sdc_file: str,
                     synth_tool: str, clock_period: float) -> List[str]:
        """
        Generate the synthesis script for one parameter set.

        For Vivado this is a TCL script; for the ASAP7 backend it is a shell
        script that runs yosys and OpenSTA. Either way the script fills the
        same per-delay-class report files, so that the JSON assembly is shared.

        Args:
            tcl_dir (str): Directory where the scripts should be stored.
            rpt_dir (str): Directory where report files should be stored.
            sdc_file (str): Path to the SDC file for constraints (Vivado only).
            synth_tool (str): Value of --synth-tool.
            clock_period (float): Clock period in nanoseconds.
        Returns:
            str: Path to the generated script.
        """
        asap7 = is_pdk(synth_tool)
        self.clock_period = clock_period
        # Create a script for each parameter set
        suffix = "sh" if asap7 else "tcl"
        tcl_file = (f"{tcl_dir}/synth_{self.top_entity_name}"
                    f"_top_{self.unique_id}.{suffix}")
        # Create a map to hold input and output ports for each report file
        map_rpt_to_ports = {}
        delay_types = list(self.list_delay_types)
        if self.unit_name in payload_condition_units:
            delay_types += [t for t in self.payload_condition_types
                            if not (t == ("data", "ready") and
                                    self.unit_name in ready_reads_no_data_units)]
        for delay_type in delay_types:
            # Obtain name of the report file for this delay type
            delay_type_str = f"{delay_type[0]}_{delay_type[1]}"
            rpt_timing = f"{rpt_dir}/rpt_timing_{self.top_entity_name}_top_{self.unique_id}_{delay_type_str}.txt"
            self.map_signals_type_to_delay_rpt[delay_type] = rpt_timing
            # Find the input and output ports for this delay type
            input_ports = self.vhdl_interface_info.get_input_ports_by_type(delay_type[0])
            output_ports = self.vhdl_interface_info.get_output_ports_by_type(delay_type[1])
            map_rpt_to_ports[rpt_timing] = {
                "input_ports": input_ports,
                "output_ports": output_ports
            }
        if asap7:
            for delay_type in self.register_delay_types:
                delay_type_str = f"{delay_type[0]}_{delay_type[1]}"
                rpt_timing = f"{rpt_dir}/rpt_timing_{self.top_entity_name}_top_{self.unique_id}_{delay_type_str}.txt"
                self.map_signals_type_to_delay_rpt[delay_type] = rpt_timing
                if delay_type[0] == self.REGISTER:
                    map_rpt_to_ports[rpt_timing] = {
                        "input_ports": [], "registers": "from",
                        "output_ports": self.vhdl_interface_info.get_output_ports_by_type(delay_type[1])}
                else:
                    map_rpt_to_ports[rpt_timing] = {
                        "input_ports": self.vhdl_interface_info.get_input_ports_by_type(delay_type[0]),
                        "registers": "to", "output_ports": []}
        # Write the script; a standard-cell backend also reports the unit's
        # longest register-to-register path (get_stage_rpt).
        if asap7:
            self.stage_rpt = f"{rpt_dir}/rpt_stage_{self.top_entity_name}_top_{self.unique_id}.txt"
            write_pdk_script(synth_tool, self.top_entity_name, self.hdl_files, tcl_file,
                             clock_period, map_rpt_to_ports, self.stage_rpt)
        else:
            write_tcl(self.top_entity_name, self.hdl_files, tcl_file, sdc_file, map_rpt_to_ports)
        self.tcl_file = tcl_file
        return tcl_file

    def get_stage_rpt(self):
        """
        The register-to-register report of a standard-cell characterization.

        Returns:
            str: its path, or None on the Vivado backend.
        """
        return getattr(self, "stage_rpt", None)

    def get_signals_type_to_rpt(self) -> dict:
        """
        Get the dictionary mapping signal types to their delays.

        Returns:
            dict: Dictionary mapping signal types to their delays.
        """
        return self.map_signals_type_to_delay_rpt

    def get_parameter_value(self, param_name: str) -> str:
        """
        Get the value of a specific parameter.

        Args:
            param_name (str): Name of the parameter to retrieve.

        Returns:
            str: Value of the specified parameter.
        """
        assert param_name in self.params, f"Parameter {param_name} not found in parameters."
        return self.params[param_name]
