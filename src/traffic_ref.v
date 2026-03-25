module traffic_ref_vec(
  input  clk, rst, VS, PB,
  output reg [2:0] light_main,
  output reg [2:0] light_side,
  output reg       walk
);

  parameter [2:0] RED = 3'b100, YEL = 3'b010, GRN = 3'b001;

  parameter MainGreenTime = 60,
            YellowTime    = 4,
            RedTime       = 3,
            SideGreenTime = 40,
            PGreenTime    = 40;

  reg [15:0] timer;

  // state flags
  reg inMainGreen, inMainYellow, inAllRed1, inSideGreen, inSideYellow, inPedGreen, inAllRed2;

  // queued requests + fairness
  reg sideReq, pedReq, lastServedPed;

  task clear;
    begin
      inMainGreen  = 0;
      inMainYellow = 0;
      inAllRed1    = 0;
      inSideGreen  = 0;
      inSideYellow = 0;
      inPedGreen   = 0;
      inAllRed2    = 0;
    end
  endtask

  always @(posedge clk or negedge rst) begin
    if (!rst) begin
      timer <= 0;
      sideReq <= 0;
      pedReq  <= 0;
      lastServedPed <= 0;
      clear();
      inMainGreen = 1;
    end else begin
      // latch requests
      if (VS) sideReq <= 1'b1;
      if (PB) pedReq  <= 1'b1;

      // timer increments (reset on transitions below)
      timer <= timer + 1;

      if (inMainGreen) begin
        if ((timer >= (MainGreenTime-1)) && (sideReq || pedReq)) begin
          clear();
          inMainYellow <= 1;
          timer <= 0;
        end
      end
      else if (inMainYellow) begin
        if (timer >= (YellowTime-1)) begin
          clear();
          inAllRed1 <= 1;
          timer <= 0;
        end
      end
      else if (inAllRed1) begin
        if (timer >= (RedTime-1)) begin
          if (pedReq && !sideReq) begin
            clear();
            inPedGreen <= 1;
            pedReq <= 0;             // consume on entry
            lastServedPed <= 1;
            timer <= 0;
          end
          else if (!pedReq && sideReq) begin
            clear();
            inSideGreen <= 1;
            sideReq <= 0;            // consume on entry
            lastServedPed <= 0;
            timer <= 0;
          end
          else if (pedReq && sideReq) begin
            clear();
            if (lastServedPed) begin
              inSideGreen <= 1;
              sideReq <= 0;
              lastServedPed <= 0;
            end else begin
              inPedGreen <= 1;
              pedReq <= 0;
              lastServedPed <= 1;
            end
            timer <= 0;
          end
          else begin
            clear();
            inMainGreen = 1;
            timer <= 0;
          end
        end
      end
      else if (inPedGreen) begin
        if (timer >= (PGreenTime-1)) begin
          clear();
          inAllRed2 <= 1;
          timer <= 0;
        end
      end
      else if (inSideGreen) begin
        if (timer >= (SideGreenTime-1)) begin
          clear();
          inSideYellow <= 1;
          timer <= 0;
        end
      end
      else if (inSideYellow) begin
        if (timer >= (YellowTime-1)) begin
          clear();
          inAllRed2 <= 1;
          timer <= 0;
        end
      end
      else if (inAllRed2) begin
        if (timer >= (RedTime-1)) begin
          clear();
          inMainGreen = 1;
          timer <= 0;
        end
      end
    end
  end

  // outputs match DUT encoding
  always @(*) begin
    light_main = GRN;
    light_side = RED;
    walk       = 1'b0;

    if (inMainGreen) begin
      light_main = GRN; light_side = RED; walk = 0;
    end
    else if (inMainYellow) begin
      light_main = YEL; light_side = RED; walk = 0;
    end
    else if (inAllRed1 || inAllRed2) begin
      light_main = RED; light_side = RED; walk = 0;
    end
    else if (inSideGreen) begin
      light_main = RED; light_side = GRN; walk = 0;
    end
    else if (inSideYellow) begin
      light_main = RED; light_side = YEL; walk = 0;
    end
    else if (inPedGreen) begin
      light_main = RED; light_side = RED; walk = 1;
    end
  end

endmodule
