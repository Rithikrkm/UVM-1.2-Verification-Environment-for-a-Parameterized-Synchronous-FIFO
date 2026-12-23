//---------------------------------------------------------
// Project : UVM FIFO Verification
// File    : fifo.sv
// Author  : Rithik Mohanan
//
// Synchronous Parameterized FIFO
//
// Features:
//   - Configurable depth and data width
//   - Single clock operation
//   - Full and empty status flags
//   - Simultaneous read and write support
//---------------------------------------------------------

module fifo #(
  parameter DEPTH = 8,
  parameter WIDTH = 8
)(
  input  logic clk,
  input  logic rst,

  input  logic wr_en,
  input  logic rd_en,

  input  logic [WIDTH-1:0] din,
  output logic [WIDTH-1:0] dout,

  output logic full,
  output logic empty
);

  // FIFO memory array
  logic [WIDTH-1:0] mem[DEPTH];
  localparam int PTR_WIDTH = (DEPTH>1)? $clog2(DEPTH) : 1;
  localparam int COUNT_WIDTH = (DEPTH>1)? $clog2(DEPTH+1) : 1;
  localparam bit USE_NATURAL_WRAP = (DEPTH>1) && ((DEPTH & (DEPTH-1)) == 0); // Check if DEPTH is a power of 2
  // Write pointer, read pointer, and occupancy count
  logic [PTR_WIDTH-1:0] wr_ptr;
  logic [PTR_WIDTH-1:0] rd_ptr;
  logic [COUNT_WIDTH-1:0] count;

  //-------------------------------------------------------
  // Sequential FIFO Operation
  //
  // Handles:
  //   1. Reset
  //   2. Write operation
  //   3. Read operation
  //   4. Occupancy count update
  //-------------------------------------------------------
  always_ff @(posedge clk or posedge rst) begin

    //-----------------------------------------------------
    // Reset FIFO state
    //-----------------------------------------------------
    if (rst) begin
      wr_ptr <= 0;
      rd_ptr <= 0;
      count  <= 0;
      dout   <= 0;
    end

    else begin

      //---------------------------------------------------
      // Write Operation
      //
      // Store input data and advance write pointer if
      // FIFO is not full.
      //---------------------------------------------------
      if (wr_en && !full) begin
        mem[wr_ptr] <= din;
        if (USE_NATURAL_WRAP) begin
          wr_ptr <= wr_ptr + 1'b1;
        end else begin
          if (wr_ptr == DEPTH-1) begin
            wr_ptr <= 0;
          end else begin
            wr_ptr <= wr_ptr + 1'b1;
          end
        end
      end

      //---------------------------------------------------
      // Read Operation
      //
      // Transfer oldest data to output and advance read
      // pointer if FIFO is not empty.
      //---------------------------------------------------
      if (rd_en && !empty) begin
        dout <= mem[rd_ptr];
        if (rd_ptr == DEPTH-1) begin
          rd_ptr <= 0;
        end else begin
          rd_ptr <= rd_ptr + 1'b1;
        end
      end

      //---------------------------------------------------
      // Update FIFO occupancy count
      //
      // Write Only : Increment count
      // Read Only  : Decrement count
      // Read+Write : Count remains unchanged
      //---------------------------------------------------
      case ({wr_en && !full, rd_en && !empty})

        2'b10: count <= count + 1;

        2'b01: count <= count - 1;

        // Simultaneous read and write maintain occupancy
        2'b11: count <= count;

      endcase

    end

  end

  //-------------------------------------------------------
  // Status Flag Generation
  //-------------------------------------------------------

  // FIFO is full when occupancy reaches maximum depth
  assign full  = (count == DEPTH);

  // FIFO is empty when no valid entries are present
  assign empty = (count == 0);

endmodule
