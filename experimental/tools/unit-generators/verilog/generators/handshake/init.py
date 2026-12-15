def generate_init(name, params):
    """handshake.init: a one-slot buffer that holds a token at reset, whose
    value is initial_value (a decimal string, the value's bits read as an
    unsigned number of `bitwidth` bits; a control when bitwidth is 0). The
    VHDL generic entities' logic (data/vhdl/handshake/generic/
    handshake_init.vhd and handshake_init_dataless.vhd) for a channel with
    no extra signals. With state_loop 1, the init of a state register's loop
    (handshake_init_state.vhd): a flag for the first cycle after reset and
    the reset value put out in it."""
    bitwidth = params.get("bitwidth", 0)
    text = str(params.get("initial_value", "0")).strip()
    state_loop = params.get("state_loop", 0)
    if not text.isdigit():
        raise ValueError(f"init {name}: initial value '{text}' is not an "
                         "unsigned decimal number")
    value = int(text)
    if bitwidth and value >= (1 << bitwidth):
        raise ValueError(f"init {name}: initial value {value} does not fit "
                         f"{bitwidth} bits")

    if state_loop:
        if not bitwidth:
            raise ValueError(f"init {name}: a state loop's init carries data")
        return f"""
// Module of init (a state register's loop)
module {name}(
  input  clk,
  input  rst,
  input  [{bitwidth - 1}:0] ins,
  input  ins_valid,
  output ins_ready,
  output [{bitwidth - 1}:0] outs,
  output outs_valid,
  input  outs_ready
);
  reg first;
  always @(posedge clk) begin
    if (rst) first <= 1'b1;
    else     first <= 1'b0;
  end
  assign outs = first ? {bitwidth}'d{value} : ins;
  assign outs_valid = ins_valid | first;
  assign ins_ready = ~first;
endmodule
"""
    control = f"""
  reg fullReg;
  wire outputValid;
  assign outputValid = ins_valid | fullReg;
  always @(posedge clk) begin
    if (rst) fullReg <= 1'b1;
    else     fullReg <= outputValid & ~outs_ready;
  end
  assign ins_ready = ~fullReg;
  assign outs_valid = outputValid;
"""
    if not bitwidth:
        return f"""
// Module of init (dataless)
module {name}(
  input  clk,
  input  rst,
  input  ins_valid,
  output ins_ready,
  output outs_valid,
  input  outs_ready
);{control}endmodule
"""
    return f"""
// Module of init
module {name}(
  input  clk,
  input  rst,
  input  [{bitwidth - 1}:0] ins,
  input  ins_valid,
  output ins_ready,
  output [{bitwidth - 1}:0] outs,
  output outs_valid,
  input  outs_ready
);{control}
  // the data register: the reset value, then the input while the slot is
  // empty, not taken, and a token arrives
  reg [{bitwidth - 1}:0] dataReg;
  wire regEnable;
  assign regEnable = ~fullReg & ins_valid & ~outs_ready;
  always @(posedge clk) begin
    if (rst)
      dataReg <= {bitwidth}'d{value};
    else if (regEnable)
      dataReg <= ins;
  end
  assign outs = fullReg ? dataReg : ins;
endmodule
"""
