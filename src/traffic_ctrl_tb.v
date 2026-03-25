`timescale 1ns/1ps

module traffic_ctrl_tb;

  // Inputs
  reg clk, rst, VS, PB;

  // DUT outputs
  wire [2:0] light_main, light_side;
  wire walk;

  // Instantiate DUT
  traffic_ctrl DUT(
    .clk(clk), .rst(rst), .VS(VS), .PB(PB),
    .light_main(light_main),
    .light_side(light_side),
    .walk(walk)
  );

  // Light encodings (same as your design)
  parameter [2:0] RED = 3'b100, YEL = 3'b010, GRN = 3'b001;

  // Timing (same as your design)
  integer MainGreenTime, SideGreenTime, PGreenTime, YellowTime, RedTime;

  integer errors;

  // Clock (10ns period)
  always #5 clk = ~clk;

  // Simple checker task
  task check;
    input cond;
    input [200*8:1] msg;
    begin
      if (!cond) begin
        errors = errors + 1;
        $display("ERROR time=%0t : %s", $time, msg);
      end
    end
  endtask

  // Press buttons for 1 clock
  task pressVS;
    begin
      VS = 1; @(posedge clk); VS = 0;
    end
  endtask

  task pressPB;
    begin
      PB = 1; @(posedge clk); PB = 0;
    end
  endtask

  // Wait N clock cycles
  task waitN;
    input integer n;
    integer i;
    begin
      for (i=0; i<n; i=i+1) @(posedge clk);
    end
  endtask

  // MAIN TEST
  initial begin
    // Set timing values (must match RTL)
    MainGreenTime = 60;
    SideGreenTime = 40;
    PGreenTime    = 40;
    YellowTime    = 4;
    RedTime       = 3;

    errors = 0;

    // Init
    clk = 0; rst = 0; VS = 0; PB = 0;

    // Reset release
    #20 rst = 1;
    #1;

    // ===========================
    // CASE 1: Default after reset
    // ===========================
    $display("CASE 1: Default after reset");
    check(light_main == GRN, "Default: main must be GREEN");
    check(light_side == RED, "Default: side must be RED");
    check(walk == 0,         "Default: walk must be 0");

    // ==================================
    // CASE 2: No requests -> stay MainGreen
    // ==================================
    $display("CASE 2: No requests -> stay MainGreen");
    waitN(20);
    check(light_main == GRN, "No requests: main should still be GREEN");
    check(light_side == RED, "No requests: side should still be RED");
    check(walk == 0,         "No requests: walk should be 0");

    // ==================================
    // CASE 3: VS only -> serve Side cycle
    // ==================================
    $display("CASE 3: VS only -> serve Side road");
    pressVS();

    // Must remain MainGreen until 60 cycles are completed
    waitN(MainGreenTime-1);
    check(light_main == GRN, "VS: before 60, main must stay GREEN");

    // Then should go MainYellow
    waitN(1);
    check(light_main == YEL, "VS: after 60, main should be YELLOW");

    // YellowTime cycles
    waitN(YellowTime);
    check(light_main == RED && light_side == RED, "VS: after yellow, must be ALL RED");

    // RedTime cycles then SideGreen
    waitN(RedTime);
    check(light_side == GRN, "VS: side should become GREEN");
    check(light_main == RED, "VS: main should be RED during side GREEN");

    // SideGreenTime cycles then SideYellow
    waitN(SideGreenTime);
    check(light_side == YEL, "VS: side should become YELLOW");

    // SideYellow then AllRed then back to MainGreen
    waitN(YellowTime);
    check(light_main == RED && light_side == RED, "VS: after side yellow -> ALL RED");
    waitN(RedTime);
    check(light_main == GRN && light_side == RED, "VS: back to MainGreen");

    // ==================================
    // CASE 4: PB only -> serve Ped cycle
    // ==================================
    $display("CASE 4: PB only -> serve Pedestrian");
    pressPB();

    waitN(MainGreenTime-1);
    waitN(1);
    check(light_main == YEL, "PB: after 60, main should be YELLOW");

    waitN(YellowTime);
    check(light_main == RED && light_side == RED, "PB: after yellow, must be ALL RED");

    waitN(RedTime);
    check(walk == 1, "PB: walk should be 1 (PedGreen)");
    check(light_main == RED && light_side == RED, "PB: roads must stay RED during walk");

    waitN(PGreenTime);
    check(walk == 0, "PB: walk should go back to 0 after ped time");

    waitN(RedTime);
    check(light_main == GRN && light_side == RED, "PB: back to MainGreen");

    // ==================================
    // CASE 5: VS + PB together (both pending)
    // Should serve one then next cycle serve the other
    // ==================================
    $display("CASE 5: VS + PB together");
    VS = 1; PB = 1; @(posedge clk); VS = 0; PB = 0;

    // wait until leaving MainGreen -> Yellow -> AllRed
    waitN(MainGreenTime);
    check(light_main == YEL, "Both: should go to MainYellow");
    waitN(YellowTime);
    check(light_main == RED && light_side == RED, "Both: should go to AllRed");

    // After AllRed, must be either SideGreen OR Walk=1
    waitN(RedTime);
    check( (light_side == GRN) || (walk == 1), "Both: should serve Side OR Ped first");

    // Wait until it returns to MainGreen again
    // (give enough time: side/ped + yellows + allreds)
    waitN(200);
    check(light_main == GRN && light_side == RED, "Both: should return to MainGreen");

    // Because both were requested, the other one must happen later.
    // We just check that within next 250 cycles we see walk=1 OR side green again.
    $display("Both: checking second service happens...");
    begin : second_service_check
      integer k;
      reg saw_ped, saw_side;
      saw_ped = 0; saw_side = 0;
      for (k=0; k<250; k=k+1) begin
        @(posedge clk);
        if (walk == 1) saw_ped = 1;
        if (light_side == GRN) saw_side = 1;
      end
      check(saw_ped && saw_side, "Both: did not see BOTH services happen within time");
    end

    // ==================================
    // CASE 6: PB during SideGreen must be queued (no immediate walk)
    // ==================================
    $display("CASE 6: PB during SideGreen queued");

    // Force side cycle again
    pressVS();
    waitN(MainGreenTime);
    waitN(YellowTime + RedTime);

    // Now we should be in SideGreen soon; wait a bit until side green appears
    begin : wait_side_green
      integer t;
      for (t=0; t<100; t=t+1) begin
        @(posedge clk);
        if (light_side == GRN) disable wait_side_green;
      end
      check(0, "Did not reach SideGreen");
    end

    // Press PB while side is green
    pressPB();
    check(walk == 0, "Queued PB: walk must NOT become 1 immediately during SideGreen");

    // After finishing side cycle and returning, we should eventually see walk=1
    $display("Queued PB: waiting to see walk=1 later...");
    begin : wait_walk_later
      integer t2;
      for (t2=0; t2<400; t2=t2+1) begin
        @(posedge clk);
        if (walk == 1) disable wait_walk_later;
      end
      check(0, "Queued PB: never saw walk=1 later");
    end

    // ===========================
    // FINAL RESULT
    // ===========================
    if (errors == 0) $display("PASS ? All test cases passed.");
    else             $display("FAIL ? errors = %0d", errors);

    $finish;
  end

endmodule
