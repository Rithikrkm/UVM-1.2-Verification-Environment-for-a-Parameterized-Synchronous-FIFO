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

initial begin
$dumpfile("fifo_directed.vcd");
$dumpvars(0, tb_directed);
  rst = 1;
  wr_en = 0;
  rd_en = 0;
  din = 0;
  #21 rst = 0;
for(int i=0; i<DEPTH;i++) begin
  fifo_cycle(1,0,i);
end
assert(full==1 && dut.count==DEPTH && empty==0 && dut.wr_ptr==0 && dut.rd_ptr==0 && dout==8'h00) else begin 
  $error("Error: FIFO should be full");
  error_count+=1;
end
fifo_cycle(1, 0, OVERFLOW_DATA);
assert(full==1 && dut.count==DEPTH && empty==0 && dut.wr_ptr==0 && dut.rd_ptr==0 && dout==8'h00) else begin 
  $error("Error: Write should not occur when FIFO is full");
  error_count+=1;
end
fifo_cycle(1, 1, RW_FULL_DATA);
assert(full==0 && dut.count==DEPTH-1 && empty==0 && dut.wr_ptr==0 && dut.rd_ptr==1 && dout==8'h00) else begin 
  $error("Error: Write should be rejected and read should occur when FIFO is full");
  error_count+=1;
end
for(int r=1; r<DEPTH;r++) begin
  fifo_cycle(0,1,0);
  if(dout !== WIDTH'(r)) begin
    $error("Error: Expected %0d, got %0d", r, dout);
    error_count+=1;
  end
  else begin
    $display("Read %0d successfully", dout);
  end
end
assert(full==0 && dut.count==0 && empty==1 && dut.wr_ptr==0 && dut.rd_ptr==0 && dout == WIDTH'(DEPTH - 1)) else begin 
  $error("Error: FIFO should be empty");
  error_count+=1;
end
fifo_cycle(0, 1, 0);
assert(full==0 && dut.count==0 && empty==1 && dut.wr_ptr==0 && dut.rd_ptr==0 && dout == WIDTH'(DEPTH - 1)) else begin 
  $error("Error: FIFO should be empty and dout should retain the output");
  error_count+=1;
end
fifo_cycle(1,1, RW_EMPTY_DATA);
assert(full==0 && dut.count==1 && empty==0 && dut.wr_ptr==1 && dut.rd_ptr==0 && dout == WIDTH'(DEPTH - 1)) else begin 
  $error("Error: Write should occur and read should be rejected when FIFO is empty");
  error_count+=1;
end
fifo_cycle(0,1,0);
assert(full==0 && dut.count==0 && empty==1 && dut.wr_ptr==1 && dut.rd_ptr==1 && dout==RW_EMPTY_DATA) else begin 
  $error("Error: fifo should become empty");
  error_count+=1;
end
$display("Total error count = %0d", error_count);

if (error_count == 0) begin
    $display("ALL TESTS PASSED");
    $finish;
end
else begin
    $fatal(1, "TEST FAILED: %0d errors detected", error_count);
end
end

endmodule 