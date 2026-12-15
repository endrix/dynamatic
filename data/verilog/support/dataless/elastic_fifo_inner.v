`timescale 1ns/1ps
module elastic_fifo_inner_dataless #(
  parameter NUM_SLOTS = 4
)(
  input  clk,
  input  rst,
  input  ins_valid,
  input  outs_ready,

  output ins_ready,
  output outs_valid
);
  generate
    if (NUM_SLOTS == 1) begin : one_slot
      // One slot: the VHDL generator's FIFO of one slot is its
      // one_slot_break_dv (fifo_break_dv.py), one valid register; the same
      // unit at its ports as the form below, without its head and tail
      // (always slot 0; $clog2(1) = 0 bits made them [-1:0], two bits each)
      // and with one register for Full and not Empty.
      reg outputValid;

      assign ins_ready = ~outputValid | outs_ready;
      assign outs_valid = outputValid;

      always @(posedge clk) begin
        if (rst)
          outputValid <= 1'b0;
        else
          outputValid <= ins_valid | (outputValid & ~outs_ready);
      end
    end else begin : slots
    wire ReadEn, WriteEn;
    reg [$clog2(NUM_SLOTS) - 1 : 0] Tail = 0, Head = 0;
    reg Full = 0, Empty = 1;

    // Ready if there is space in the FIFO
    assign ins_ready = ~Full | outs_ready;

    // Read if next can accept and there is sth in FIFO to read
    assign ReadEn = (outs_ready & ~Empty);
    assign outs_valid = ~Empty;
    assign WriteEn = ins_valid & (~Full | outs_ready);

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
