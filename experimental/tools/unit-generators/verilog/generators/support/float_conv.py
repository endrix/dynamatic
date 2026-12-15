"""IEEE-754 conversions as Verilog functions, each the value the VHDL
generators' IEEE float_pkg call gives (GHDL's float_generic_pkg-body.vhdl,
read for the cases that matter), for the units whose VHDL is that call:
extf (resize to float64), fptosi (to_signed, round_zero), sitofp and uitofp
(to_float of a signed or unsigned, round_nearest: to nearest, ties to even).
Where float_pkg returns 'X' (a NaN converted to an integer) these return
zero. And generate_delay_stages: the VHDL unary support's data delay."""


def f32_to_f64():
    """float_pkg resize(float32 -> float64): a zero keeps its sign; an
    infinity or a NaN keeps its sign and payload (the size-increase path
    copies the fraction); a denormal single is normalized (exact in a
    double); a normal one is rebiased (+896)."""
    return """
  function [63:0] f32_to_f64(input [31:0] x);
    reg [22:0] m;
    reg [22:0] nm;
    reg [10:0] pe;
    integer p, k;
    begin
      m = x[22:0];
      if (x[30:23] == 8'hff)
        f32_to_f64 = {x[31], 11'h7ff, m, 29'd0};
      else if (x[30:23] != 8'd0)
        f32_to_f64 = {x[31], {3'd0, x[30:23]} + 11'd896, m, 29'd0};
      else if (m == 23'd0)
        f32_to_f64 = {x[31], 63'd0};
      else begin
        // a denormal: m * 2^-149, its leading one at bit p
        p = 0;
        for (k = 0; k < 23; k = k + 1)
          if (m[k]) p = k;
        nm = m << (23 - p);
        pe = p + 874;
        f32_to_f64 = {x[31], pe, nm, 29'd0};
      end
    end
  endfunction
"""


def f32_to_i32():
    """float_pkg to_signed(float32, 32, round_zero): a zero or a denormal is
    0, an infinity saturates, a NaN is 'X' there (0 here); otherwise the
    magnitude truncated toward zero, saturating past the 32-bit range."""
    return """
  function [31:0] f32_to_i32(input [31:0] x);
    reg [31:0] frac, res;
    begin
      if (x[30:23] == 8'hff)
        f32_to_i32 = (x[22:0] != 23'd0) ? 32'd0 : (x[31] ? 32'h80000000 : 32'h7fffffff);
      else if (x[30:23] == 8'd0)
        f32_to_i32 = 32'd0;
      else begin
        if (x[30:23] > 8'd158)
          frac = 32'hffffffff;
        else
          frac = {1'b1, x[22:0], 8'd0} >> (8'd158 - x[30:23]);
        res = {1'b0, frac[30:0]};
        if (x[31])
          f32_to_i32 = frac[31] ? 32'h80000000 : (~res + 32'd1);
        else
          f32_to_i32 = frac[31] ? 32'h7fffffff : res;
      end
    end
  endfunction
"""


def int_to_f32(fname, width, signed):
    """float_pkg to_float(signed or unsigned of `width` bits) as a float32:
    zero is +0; otherwise the magnitude (an unsigned is a signed one bit
    wider, never negative), its leading one at bit p, the 23 bits below it
    rounded to nearest, ties to even, on the bits below those; a carry out
    of the fraction moves the exponent; p past 127 is an infinity."""
    n = width  # bits of the magnitude
    top = n - 1
    s = f"""
  function [31:0] {fname}(input [{width - 1}:0] x);
    reg sign;
    reg [{n - 1}:0] mag, sh;
    reg [22:0] fract;
    reg [23:0] sum;
    reg rnd;
    reg [7:0] ex;
    integer p, k;
    begin
      if (x == {width}'d0)
        {fname} = 32'd0;
      else begin
"""
    if signed:
        s += f"""        sign = x[{width - 1}];
        mag = sign ? (~x + {width}'d1) : x;
"""
    else:
        s += """        sign = 1'b0;
        mag = x;
"""
    s += f"""        p = 0;
        for (k = 0; k < {n}; k = k + 1)
          if (mag[k]) p = k;
        if (p > 127)
          {fname} = {{sign, 8'hff, 23'd0}};
        else begin
          sh = mag << ({top} - p);
"""
    if top > 23:
        rem_hi = top - 24  # remainder bits [rem_hi:0]
        s += f"""          fract = sh[{top - 1}:{top - 23}];
"""
        if rem_hi >= 1:
            s += f"""          rnd = sh[{rem_hi}] & ((|sh[{rem_hi - 1}:0]) | fract[0]);
"""
        else:
            s += f"""          rnd = sh[0] & fract[0];
"""
        s += f"""          sum = {{1'b0, fract}} + rnd;
          ex = p + sum[23] + 127;
          {fname} = {{sign, ex, sum[22:0]}};
"""
    else:
        # no bit below the fraction: exact
        if top >= 1:
            s += f"""          fract = 23'd0;
          fract[22 -: {top}] = sh[{top - 1}:0];
"""
        else:
            s += """          fract = 23'd0;
"""
        s += f"""          ex = p + 127;
          {fname} = {{sign, ex, fract}};
"""
    s += f"""        end
      end
    end
  endfunction
"""
    return s


def generate_delay_stages(src, dst, bitwidth, latency):
    """The data delayed by `latency` register stages, one per slot of the
    valid propagation buffer generate_unary puts behind a unit of that
    latency, all enabled by its ready (valid_buffer_ready) and cleared by the
    reset: the VHDL unary support's generate_delay_stages. At latency 0 a
    wire. Returns (signals, body)."""
    if latency == 0:
        return "", f"assign {dst} = {src};"
    signals = f"reg [{bitwidth - 1}:0] delay_stages [0:{latency - 1}];\n  integer stage;"
    body = f"""assign {dst} = delay_stages[{latency - 1}];
  always @(posedge clk) begin
    if (rst) begin
      for (stage = 0; stage < {latency}; stage = stage + 1)
        delay_stages[stage] <= {bitwidth}'d0;
    end else if (valid_buffer_ready) begin
      delay_stages[0] <= {src};
      for (stage = 1; stage < {latency}; stage = stage + 1)
        delay_stages[stage] <= delay_stages[stage - 1];
    end
  end"""
    return signals, body
