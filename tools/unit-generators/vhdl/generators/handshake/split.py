from generators.support.logic import generate_or_n
from generators.support.eager_fork_register_block import (
    generate_eager_fork_register_block,
)


def _fail(name, why):
    raise ValueError(f"split {name}: {why}")


def generate_split(name, params):
    """handshake.split: an eager fork whose output k is bits [offsets[k],
    offsets[k] + widths[k]) of the token. The control is the eager fork's,
    one register an output (the fork's first form, which an elastic round
    keeps at every size); the data are wires to the token's. One output is
    the window alone: valid and ready straight through, no register."""
    width = params["input_width"]
    offsets = list(params["offsets"])
    widths = list(params["widths"])
    if width < 1:
        _fail(name, f"a token of {width} bits")
    if not offsets or len(offsets) != len(widths):
        _fail(name, f"{len(offsets)} offsets and {len(widths)} widths: "
              "one of each an output, at least one output")
    for k, (o, w) in enumerate(zip(offsets, widths)):
        if w < 1 or o < 0 or o + w > width:
            _fail(name, f"output {k} is bits [{o}, {o + w}) of a token "
                  f"of {width} bits")
    size = len(offsets)

    ports = ["clk : in std_logic", "rst : in std_logic",
             f"ins : in std_logic_vector({width} - 1 downto 0)",
             "ins_valid : in std_logic", "ins_ready : out std_logic"]
    for k, w in enumerate(widths):
        ports += [f"outs{k} : out std_logic_vector({w} - 1 downto 0)",
                  f"outs{k}_valid : out std_logic",
                  f"outs{k}_ready : in std_logic"]
    entity = f"""
library ieee;
use ieee.std_logic_1164.all;

-- Entity of split
entity {name} is
  port (
    """ + ";\n    ".join(ports) + """
  );
end entity;
"""

    windows = "\n".join(
        f"  outs{k} <= ins({o + w - 1} downto {o});"
        for k, (o, w) in enumerate(zip(offsets, widths)))

    if size == 1:
        architecture = f"""
-- Architecture of split
architecture arch of {name} is
begin
{windows}
  outs0_valid <= ins_valid;
  ins_ready   <= outs0_ready;
end architecture;
"""
        return entity + architecture

    or_n_name = f"{name}_or_n"
    regblock_name = f"{name}_regblock"
    dependencies = generate_or_n(or_n_name, {"size": size}) + \
        generate_eager_fork_register_block(regblock_name)
    readies = "\n".join(f"  outsReady({k}) <= outs{k}_ready;"
                        for k in range(size))
    valids = "\n".join(f"  outs{k}_valid <= outsValid({k});"
                       for k in range(size))
    architecture = f"""
-- Architecture of split
architecture arch of {name} is
  signal blockStopArray : std_logic_vector({size} - 1 downto 0);
  signal outsValid      : std_logic_vector({size} - 1 downto 0);
  signal outsReady      : std_logic_vector({size} - 1 downto 0);
  signal anyBlockStop   : std_logic;
  signal backpressure   : std_logic;
begin
  anyBlockFull : entity work.{or_n_name}
    port map(
      blockStopArray,
      anyBlockStop
    );

  ins_ready    <= not anyBlockStop;
  backpressure <= ins_valid and anyBlockStop;

{readies}

  generateBlocks : for i in {size} - 1 downto 0 generate
    regblock : entity work.{regblock_name}(arch)
      port map(
        -- inputs
        clk          => clk,
        rst          => rst,
        ins_valid    => ins_valid,
        outs_ready   => outsReady(i),
        backpressure => backpressure,
        -- outputs
        outs_valid => outsValid(i),
        blockStop  => blockStopArray(i)
      );
  end generate;

{valids}
{windows}
end architecture;
"""
    return dependencies + entity + architecture
