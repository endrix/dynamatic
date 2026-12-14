def _fail(name, why):
    raise ValueError(f"concat {name}: {why}")


def generate_concat(name, params):
    """handshake.concat: a join of its inputs whose token is their data side
    by side, input 0 in the low bits. Valid when every input is; an input is
    ready when the token is taken and every other input is valid (the
    join's). The data are wires."""
    widths = list(params["widths"])
    if not widths:
        _fail(name, "no input")
    for k, w in enumerate(widths):
        if w < 1:
            _fail(name, f"input {k} of {w} bits")
    size = len(widths)
    total = sum(widths)

    ports = ["clk : in std_logic", "rst : in std_logic"]
    for k, w in enumerate(widths):
        ports += [f"ins{k} : in std_logic_vector({w} - 1 downto 0)",
                  f"ins{k}_valid : in std_logic",
                  f"ins{k}_ready : out std_logic"]
    ports += [f"outs : out std_logic_vector({total} - 1 downto 0)",
              "outs_valid : out std_logic", "outs_ready : in std_logic"]
    entity = f"""
library ieee;
use ieee.std_logic_1164.all;

-- Entity of concat
entity {name} is
  port (
    """ + ";\n    ".join(ports) + """
  );
end entity;
"""

    at, pieces = 0, []
    for k, w in enumerate(widths):
        pieces.append(f"  outs({at + w - 1} downto {at}) <= ins{k};")
        at += w
    pieces = "\n".join(pieces)

    if size == 1:
        architecture = f"""
-- Architecture of concat
architecture arch of {name} is
begin
{pieces}
  outs_valid <= ins0_valid;
  ins0_ready <= outs_ready;
end architecture;
"""
        return entity + architecture

    valids = "\n".join(f"  insValid({k}) <= ins{k}_valid;"
                       for k in range(size))
    readies = "\n".join(f"  ins{k}_ready <= insReady({k});"
                        for k in range(size))
    # An input's ready is the token taken and every OTHER input valid (no
    # input's ready reads its own valid): the readies after it a suffix AND
    # that starts at the output's ready, the valids before it a prefix AND,
    # three gates an input, as a chain of two-input joins has (the join's
    # pairwise form is quadratic in the inputs). Process variables, not a
    # signal vector whose bits read each other: a simulator settles such a
    # vector one bit an iteration, and a long one does not converge.
    architecture = f"""
-- Architecture of concat
architecture arch of {name} is
  signal insValid : std_logic_vector({size} - 1 downto 0);
  signal insReady : std_logic_vector({size} - 1 downto 0);
begin
{valids}

  process (insValid, outs_ready)
    variable validBelow : std_logic;
    variable readyAbove : std_logic;
    variable readyOf    : std_logic_vector({size} - 1 downto 0);
  begin
    readyAbove := outs_ready;
    for i in {size} - 1 downto 0 loop
      readyOf(i) := readyAbove;
      readyAbove := readyAbove and insValid(i);
    end loop;
    validBelow := '1';
    for i in 0 to {size} - 1 loop
      insReady(i) <= validBelow and readyOf(i);
      validBelow := validBelow and insValid(i);
    end loop;
    outs_valid <= validBelow;
  end process;

{readies}
{pieces}
end architecture;
"""
    dependencies = ""
    return dependencies + entity + architecture
