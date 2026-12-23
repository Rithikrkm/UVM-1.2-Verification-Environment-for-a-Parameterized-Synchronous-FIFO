`timescale 1ns/1ps
module tb_directed;
parameter DEPTH = 8;
parameter WIDTH = 8;
localparam logic [WIDTH-1:0] OVERFLOW_DATA = '1;
localparam logic [WIDTH-1:0] RW_FULL_DATA = 8'hAC;
localparam logic [WIDTH-1:0] RW_EMPTY_DATA = 8'hAA;
logic clk;
logic rst;
logic wr_en;
logic rd_en;
logic [WIDTH-1:0] din;
logic [WIDTH-1:0] dout;
logic full;
logic empty;
fifo #(.DEPTH(DEPTH), .WIDTH(WIDTH)) dut (
  .clk(clk),
  .rst(rst),
  .wr_en(wr_en),
  .rd_en(rd_en),
  .din(din),
  .dout(dout),
  .full(full),
  .empty(empty)
);

initial clk = 0;
always #5 clk = ~clk;

task automatic fifo_cycle(
  input logic wr, 
  input logic rd,
  input logic [WIDTH-1:0] data
);
@(negedge clk);
wr_en=wr;
rd_en=rd;
din=data;
@(posedge clk);
#1;
$display("Time=%0t wr_en=%b  rd_en=%b din=%h dout=%h full=%b empty=%b count=%0d wr_pntr=%0d rd_pntr=%0d",$time,wr_en,rd_en,din,dout,full,empty,dut.count,dut.wr_ptr,dut.rd_ptr);
endtask

int error_count = 0;

task automatic check_state(
  input int exp_count,
  input int exp_wr,
  input int exp_rd,
  input logic [WIDTH-1:0] exp_dout,
  input string test_name
);

  assert(
    dut.count == exp_count &&
    dut.wr_ptr == exp_wr &&
    dut.rd_ptr == exp_rd &&
    full == (exp_count == DEPTH) &&
    empty == (exp_count == 0) &&
    dout == exp_dout
  ) else begin
    $error("FAILED: %s", test_name);
    error_count++;
  end

endtask

initial begin
  $dumpfile("fifo_directed.vcd");
  $dumpvars(0, tb_directed);

  rst = 1;
  wr_en = 0;
  rd_en = 0;
  din = 0;

  #21 rst = 0;

  check_state(0, 0, 0, '0, "Initial reset");

  // 1. Fill FIFO
  for (int i = 0; i < DEPTH; i++) begin
    fifo_cycle(1, 0, WIDTH'(i));
    check_state(i+1, (i+1)%DEPTH, 0, '0, "Write");
  end

  // 2. Overflow protection
  fifo_cycle(1, 0, OVERFLOW_DATA);
  check_state(DEPTH, 0, 0, '0, "Overflow");

  // 3. Simultaneous read/write when full
  fifo_cycle(1, 1, RW_FULL_DATA);
  check_state(DEPTH-1, 0, 1%DEPTH, '0, "RW full");

  // 4. Drain FIFO and verify data ordering
  for (int r = 1; r < DEPTH; r++) begin
    fifo_cycle(0, 1, '0);
    check_state(DEPTH-r-1, 0, (r+1)%DEPTH,
                WIDTH'(r), "Read");
  end

  // 5. Underflow protection
  fifo_cycle(0, 1, '0);
  check_state(0, 0, 0, WIDTH'(DEPTH-1), "Underflow");

  // 6. Simultaneous read/write when empty
  fifo_cycle(1, 1, RW_EMPTY_DATA);
  check_state(1, 1%DEPTH, 0,
              WIDTH'(DEPTH-1), "RW empty");

  // 7. Idle state retention
  fifo_cycle(0, 0, '0);
  check_state(1, 1%DEPTH, 0,
              WIDTH'(DEPTH-1), "Idle");

  // 8. Simultaneous read/write at partial occupancy
  if (DEPTH > 1) begin
    fifo_cycle(1, 1, OVERFLOW_DATA);
    check_state(1, 2%DEPTH, 1%DEPTH,
                RW_EMPTY_DATA, "RW partial");

    fifo_cycle(0, 1, '0);
    check_state(0, 2%DEPTH, 2%DEPTH,
                OVERFLOW_DATA, "Read replacement data");
  end
  else begin
    fifo_cycle(0, 1, '0);
    check_state(0, 0, 0, RW_EMPTY_DATA, "Depth-one read");
  end

  // 9. Reset a non-empty FIFO
  fifo_cycle(1, 0, '1);

  wr_en = 0;
  rd_en = 0;

  #1 rst = 1;
  #1;

  check_state(0, 0, 0, '0, "Mid-operation reset");

  @(negedge clk);
  rst = 0;

  fifo_cycle(0, 1, '0);
  check_state(0, 0, 0, '0, "Read after reset");

  // Final result
  $display("Total error count = %0d", error_count);

  if (error_count == 0) begin
    $display("ALL TESTS PASSED");
    $finish;
  end
  else begin
    $fatal(1, "TEST FAILED: %0d errors", error_count);
  end
end

endmodule