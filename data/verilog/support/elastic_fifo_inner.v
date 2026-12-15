`timescale 1ns/1ps
module elastic_fifo_inner #(
  parameter NUM_SLOTS = 2,
  parameter DATA_TYPE = 32
) (
  input  clk,
  input  rst,
  input  [DATA_TYPE - 1 : 0] ins,
  input  ins_valid,
  input  outs_ready,

  output [DATA_TYPE - 1 : 0] outs,
  output outs_valid,
  output ins_ready
);

  generate
    if (NUM_SLOTS == 1) begin : one_slot
      // One slot: the VHDL generator's FIFO of one slot is its
      // one_slot_break_dv (fifo_break_dv.py), a valid register and a data
      // register the reset clears, written on a transfer in; the same unit at
      // its ports as the memory form below, without its head and tail (always
      // slot 0) and with one register for Full and not Empty.
      reg outputValid;
      reg [DATA_TYPE - 1 : 0] dataReg;
      wire inputReady;

      assign inputReady = ~outputValid | outs_ready;
      assign ins_ready = inputReady;
      assign outs_valid = outputValid;
      assign outs = dataReg;

      always @(posedge clk) begin
        if (rst)
          outputValid <= 1'b0;
        else
          outputValid <= ins_valid | (outputValid & ~outs_ready);
      end

      always @(posedge clk) begin
        if (rst)
          dataReg <= {DATA_TYPE{1'b0}};
        else if (inputReady & ins_valid)
          dataReg <= ins;
      end
    end else begin : slots
    localparam PTR_WIDTH = $clog2(NUM_SLOTS);

    // Internal Signal Definition
    wire ReadEn, WriteEn;
    reg [PTR_WIDTH - 1 : 0] Tail = 0, Head = 0;
    reg Full = 0, Empty = 1;
    reg [DATA_TYPE - 1 : 0] Memory[0 : NUM_SLOTS - 1];
  
    // Ready if there is space in the FIFO
    assign ins_ready = ~Full | outs_ready;

    // Read if next can accept and there is sth in FIFO to read
    assign ReadEn = (outs_ready & ~Empty);
    assign outs_valid = ~Empty;
    assign WriteEn = ins_valid & (~Full | outs_ready);
    assign outs = Memory[Head];

    // no initial memory content: the VHDL FIFO's has none, and a slot is
    // written before it is read

    always @(posedge clk) begin
      if (rst) begin
      
      end else if (WriteEn) begin
        Memory[Tail] <= ins;
      end
    end

    // Update Tail
    always @(posedge clk) begin
      if (rst) begin
        Tail <= 0;
      end else begin
        if (WriteEn) begin
          Tail <= (Tail + 1 == NUM_SLOTS) ? 0 : Tail + 1;
        end
      end  
    end

    // Update Head
    always @(posedge clk) begin
      if (rst) begin
        Head <= 0;
      end else begin
        if (ReadEn) begin
          Head <= (Head + 1 == NUM_SLOTS) ? 0 : Head + 1;
        end
      end 
    end

    // Update Full
    always @(posedge clk) begin
      if (rst) begin
        Full <= 0;
      end else begin
        // If only filling but not emptying
        if (WriteEn & ~ReadEn) begin
          // If new tail index will reach head index
          if (((Tail + 1 == NUM_SLOTS) ? 0 : Tail + 1) == Head) begin
            Full <= 1;
          end
        end else if (~WriteEn & ReadEn) begin
          // if only emptying but not filling
          Full <= 0;
        end
      end
    end

    // Update Empty
    always @(posedge clk) begin
      if (rst) begin
        Empty <= 1;
      end else begin
        // If only emptying but not filling
        if (~WriteEn & ReadEn) begin
          if (((Head + 1 == NUM_SLOTS) ? 0 : Head + 1) == Tail) begin
            Empty <= 1;
          end
        end else if (WriteEn & ~ReadEn) begin
          // If only filling but not emptying
          Empty <= 0;
        end
      end
    end
    end
  endgenerate

endmodule
