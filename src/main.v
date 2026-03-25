module traffic_ctrl(
  input clk, rst, VS, PB,
  output reg [2:0] light_main,
  output reg [2:0] light_side,
  output reg walk
);

  parameter [2:0] RED = 3'b100, YEL = 3'b010, GRN = 3'b001;	// Light encodings: {RED, YEL, GRN}

  parameter MainGreenTime = 60,SideGreenTime= 40,PGreenTime= 40,YellowTime= 4,RedTime = 3;
	
  // State encoding
  parameter [2:0] MainGreen = 3'b000,MainYellow = 3'b001,AllRed1 = 3'b010,SideGreen = 3'b011,SideYellow = 3'b100,PGreen= 3'b101,AllRed2 = 3'b110;

  reg [2:0]  PrState, NxtState;
  reg [15:0] timer;

  reg sideReq,pedReq,lastServedPed;// flags

    always @(posedge clk or negedge rst) begin
    if (~rst) begin 
	  PrState <= MainGreen;
      timer <= 16'd0;
    end
    else begin
      PrState <= NxtState;
	  if (NxtState != PrState) 
		  timer <= 16'd0;
      else
        timer <= timer + 16'd1;
    end
  end

  always @(posedge clk or negedge rst) begin
    if (~rst) begin
      sideReq <= 1'b0;
      pedReq <= 1'b0;
      lastServedPed <= 1'b0;
    end
    else begin
      if (VS) sideReq <= 1'b1;
      if (PB) pedReq  <= 1'b1;
	  
      if (PrState != NxtState) begin
  		if (NxtState == SideGreen) sideReq <= 1'b0;
  		if (NxtState == PGreen)    pedReq  <= 1'b0;
	  end

      if (PrState == AllRed1 && timer >= (RedTime-1)) begin
        if (NxtState == PGreen) lastServedPed <= 1'b1;
        else if (NxtState == SideGreen) lastServedPed <= 1'b0;
      end
    end
  end

always @(*) begin
  NxtState = PrState;
  case (PrState)
    MainGreen:if ((timer >= (MainGreenTime - 1)) && (sideReq || pedReq)) NxtState = MainYellow;

    MainYellow:if (timer >= (YellowTime - 1)) NxtState = AllRed1;

    AllRed1: begin
      if (timer >= (RedTime - 1)) begin
        if (pedReq && !sideReq)
          NxtState = PGreen;
        else if (!pedReq && sideReq)
          NxtState = SideGreen;
        else if (pedReq && sideReq)
          NxtState = (lastServedPed) ? SideGreen : PGreen;
        else
          NxtState = MainGreen;
      end
    end

    PGreen:if (timer >= (PGreenTime - 1))NxtState = AllRed2;		  
		
    SideGreen:if (timer >= (SideGreenTime - 1)) NxtState = SideYellow;
		
    SideYellow:if (timer >= (YellowTime - 1)) NxtState = AllRed2;

    AllRed2:if (timer >= (RedTime - 1)) NxtState = MainGreen;
		
    default: NxtState = MainGreen;

  endcase
end


  always @(*) begin
    light_main = GRN;
    light_side = RED;
    walk = 1'b0;

    case (PrState)
      MainGreen: begin
        light_main = GRN;
        light_side = RED;
        walk = 1'b0;
      end

      MainYellow: begin
        light_main = YEL;
        light_side = RED;
        walk = 1'b0;
      end

      AllRed1: begin
        light_main = RED;
        light_side = RED;
        walk = 1'b0;
      end

      SideGreen: begin
        light_main = RED;
        light_side = GRN;
        walk = 1'b0;
      end

      SideYellow: begin
        light_main = RED;
        light_side = YEL;
        walk = 1'b0;
      end

      AllRed2: begin
        light_main = RED;
        light_side = RED;
        walk = 1'b0;
      end

      PGreen: begin
        light_main = RED;
        light_side = RED;
        walk = 1'b1; 
      end
    endcase
  end

endmodule
