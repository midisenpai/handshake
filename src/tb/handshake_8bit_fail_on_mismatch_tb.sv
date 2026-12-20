
// Checks the FAIL_ON_MISMATCH=1 slave: matching beats must pass, a mismatched
// beat must end the simulation with $fatal.
//
// Default run      : expects TEST PASSED and exit code 0
// +mismatch plusarg: corrupts one beat, expects a nonzero exit ($fatal)
module handshake_8bit_fail_on_mismatch_tb;

   logic clk  = 0;
   logic rstn = 0;

   handshake_if #(.DATA_BITS(8)) connector(.clk(clk), .arstn(rstn));

   always #10 clk = ~clk;
   initial #100 rstn = '1;

   localparam int NUM_BEATS = 32;

   initial begin
      logic [7:0] beats[NUM_BEATS];
      logic [7:0] got;

      foreach (beats[i]) beats[i] = 8'($urandom);

      #500ns;

      // Expected beats must be queued before the master sends them
      foreach (beats[i]) dut_slave.expect_beat(beats[i]);

      foreach (beats[i]) begin
	 if ($test$plusargs("mismatch") && i == NUM_BEATS/2)
	   dut_master.put_simple_beat(~beats[i]);
	 else
	   dut_master.put_simple_beat(beats[i]);
      end

      // Every beat must arrive, in order
      foreach (beats[i]) begin
	 dut_slave.get_beat(got);
	 if (got !== beats[i]) begin
	    $display("TEST FAILED: beat %0d received '%x', expected '%x'", i, got, beats[i]);
	    $fatal(1, "TEST FAILED");
	 end
      end

      if ($test$plusargs("mismatch")) begin
	 $display("TEST FAILED: the mismatched beat did not trigger $fatal");
	 $fatal(1, "TEST FAILED");
      end

      $display("TEST PASSED");
      $finish;
   end

   initial begin
      #1ms;
      $display("TEST FAILED: timeout");
      $fatal(1, "TEST FAILED: timeout");
   end

   handshake_master dut_master(connector);
   handshake_slave  #(.ALWAYS_READY(0), .FAIL_ON_MISMATCH(1)) dut_slave(connector);
endmodule // handshake_8bit_fail_on_mismatch_tb
