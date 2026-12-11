module War_FSM(
    input clk, 
    input rst, 
    input key1_db, // Clean debounced KEY[1]
    input key2_db, // Clean debounced KEY[2]
    output reg [5:0] p1_top_card, 
    output reg [5:0] p2_top_card, 
    output reg [5:0] p1_score, 
    output reg [5:0] p2_score, 
    output reg [2:0] state, 
    output reg [1:0] winner 
);
 
  
  
  
  //Change shuffle to a million times
  //Figure out why its random
  reg [5:0] deck [0:51];
  reg [5:0]p1_hand [0:25];
  reg [5:0]p2_hand [0:25];
  reg [4:0]p1_cards_left;
  reg [4:0]p2_cards_left;
  reg [5:0] active_cards;

 
  wire [7:0] lfsr_out;
  wire [5:0] rand_slot;
  reg  [7:0] seed_val;
  reg        en_seed;
  reg  [5:0] shuffle_idx;
  reg  [5:0] temp_card;
  reg  [1:0] war_count;
  reg       war_phase;
  integer i, s, r;
  reg key1_prev;
  reg key2_prev;

  wire key1_pressed = (key1_prev == 1'b0) && (key1_db == 1'b1);
  wire key2_pressed = (key2_prev == 1'b0) && (key2_db == 1'b1);
  
  

  
  assign rand_slot = lfsr_out[5:0] % 6'd52;
  
 
  lfsr card_rng (
      .clk    (clk),
      .rst    (rst),
      .seed   (seed_val),
      .en_seed(en_seed),
      .number (lfsr_out)
  );
 
 
 reg [4:0] p1_index;
reg [4:0] p2_index;
  
  
  localparam START = 3'b000;
  localparam SHUFFLE = 3'b001;
  localparam DEAL  = 3'b010;
  localparam P1_TURN  = 3'b011;
  localparam P2_TURN  = 3'b100;
  localparam COMPARISON  = 3'b101;
  localparam WAR  = 3'b110;
  localparam GAME_OVER  = 3'b111;
  
 
 
  always@(posedge clk or negedge rst)
    if (rst == 1'b0) begin
      state <= START;
      p1_score <= 6'd0;
      p2_score <= 6'd0;
      p1_cards_left <= 5'd0;
      p2_cards_left <= 5'd0;
      shuffle_idx <= 6'd0;
      p1_top_card <= 6'd63;
      p2_top_card <= 6'd63;
      seed_val <= seed_val + 8'd1;
      en_seed <= 1'b1;
      war_count <= 2'b0;
      war_phase <= 1'b0;
      winner <= 2'b00;
      active_cards <= 6'd0;
		
		key1_prev <= 1'b1;
      key2_prev <= 1'b1;
    end
  else begin
  
			key1_prev <= key1_db;
        key2_prev <= key2_db;
		  
		  en_seed   <= en_seed; // Holds its value by default unless explicitly changed
        seed_val  <= seed_val;
    case(state)
      START: begin
        en_seed <= 1'b0;
       
       for (s = 0; s < 4; s = s + 1) begin
  for (r = 1; r <= 13; r = r + 1) begin
    deck[(s * 13) + (r - 1)] <= {s[1:0], r[3:0]};
  end
end
       shuffle_idx <= 6'd0;
       state <= SHUFFLE;
       
      end
 
  SHUFFLE: begin
    if (rand_slot < 6'd52)
      begin
      deck[shuffle_idx] <= deck[rand_slot];
    deck[rand_slot] <= deck[shuffle_idx];
     
        if (shuffle_idx == 6'd51)
      state <= DEAL;
      else
        shuffle_idx <= shuffle_idx + 6'd1;
    end
       
      end
    DEAL: begin
      for (i = 0; i < 26; i = i + 1)
      p1_hand[i] <= deck[i];
   
      for (i = 26; i < 52; i = i + 1)
        p2_hand[i-26] <= deck[i];
     
      p1_cards_left <= 5'd26;
      p2_cards_left <= 5'd26;
      state <= P1_TURN;
   
    end
     
      P1_TURN:begin
        if(p1_cards_left == 5'b0)
          state <= GAME_OVER;
      else
        if (key1_pressed) begin
    p1_top_card <= p1_hand[p1_index];
    active_cards <= active_cards + 1'b1;
    p1_index <= p1_index + 1'b1; // Move to the next card
    p1_cards_left <= p1_cards_left - 1'b1;
    state <= P2_TURN;
end
     end
       
        P2_TURN: begin
        if(p2_cards_left == 5'b0)
          state <= GAME_OVER;
      else
		if (key2_pressed) begin
    p2_top_card <= p2_hand[p2_index];
    active_cards <= active_cards + 1'b1;
    p2_index <= p2_index + 1'b1; // Move to the next card
    p2_cards_left <= p2_cards_left - 1'b1;
    state <= COMPARISON;
end
        
      
      end
      COMPARISON: begin
        if (p1_top_card[3:0] > p2_top_card[3:0]) begin
          p1_score <= p1_score + active_cards;
          active_cards <= 6'b0;
      state <= P1_TURN;
        end
        else if (p2_top_card[3:0] > p1_top_card[3:0]) begin
          p2_score <= p2_score + active_cards;
          active_cards <= 6'b0;
       state <= P1_TURN;
        end
     
      else begin
          state <= WAR;
      end
      end
       
    WAR: begin
    // 1. Check if both players have enough cards (at least 3)
    if (p1_cards_left < 3'd3 || p2_cards_left < 3'd3) begin
        state <= GAME_OVER;
    end
    else begin
        if (war_phase == 1'b0) begin
            // --- PLAYER 1 DRAWS 3 WAR CARDS ---
            if (key1_pressed) begin
              p1_top_card <= p1_hand[0];
              active_cards <= active_cards + 1;
                
               // Stores the final face-up card on the 3rd draw
                for (i = 0; i < 25; i = i + 1) begin
                    p1_hand[i] <= p1_hand[i + 1];
                end
                p1_cards_left <= p1_cards_left - 1'b1;
               
                if (war_count == 2'd2) begin
                    war_count <= 2'd0;
                    war_phase <= 1'b1; // Switch over to Player 2's turn
                end  
                else begin
                    war_count <= war_count + 1'b1;
                end
            end
        end
		
        else begin
            // --- PLAYER 2 DRAWS 3 WAR CARDS ---
            if (key2_pressed) begin
                p2_top_card <= p2_hand[0];
               active_cards <= active_cards + 1;// Stores the final face-up card on the 3rd draw
                for (i = 0; i < 25; i = i + 1) begin
                    p2_hand[i] <= p2_hand[i + 1];
                end
                p2_cards_left <= p2_cards_left - 1'b1;
               
                if (war_count == 2'd2) begin
                    war_count <= 2'd0;
                    war_phase <= 1'b0;
                   // Reset phase for future wars
                    state <= COMPARISON;   // Both finished! Go compare the final cards.
                end
					 
                else begin
                    war_count <= war_count + 1'b1;
                end
            end
        end
    end
     
end
       
        GAME_OVER: begin
        if (p1_score > p2_score)
          winner <= 2'b01;
          else if (p2_score > p1_score)
          winner <= 2'b10;
            else
              winner <= 2'b11;
        state <= GAME_OVER;
        end
         
         
         
         
     
       
   
     
         
         
         


    endcase
   
 

  end
endmodule 