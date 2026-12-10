module vga_driver_to_frame_buf (

    //////////// ADC //////////
//output           ADC_CONVST,
//output           ADC_DIN,
//input           ADC_DOUT,
//output           ADC_SCLK,

//////////// Audio //////////
//input           AUD_ADCDAT,
//inout           AUD_ADCLRCK,
//inout           AUD_BCLK,
//output           AUD_DACDAT,
//inout           AUD_DACLRCK,
//output           AUD_XCK,

//////////// CLOCK //////////
//input           CLOCK2_50,
//input           CLOCK3_50,
//input           CLOCK4_50,
input           CLOCK_50,

//////////// SDRAM //////////
//output    [12:0] DRAM_ADDR,
//output     [1:0] DRAM_BA,
//output           DRAM_CAS_N,
//output           DRAM_CKE,
//output           DRAM_CLK,
//output           DRAM_CS_N,
//inout    [15:0] DRAM_DQ,
//output           DRAM_LDQM,
//output           DRAM_RAS_N,
//output           DRAM_UDQM,
//output           DRAM_WE_N,

//////////// I2C for Audio and Video-In //////////
//output           FPGA_I2C_SCLK,
//inout           FPGA_I2C_SDAT,

//////////// SEG7 //////////
output     [6:0] HEX0,
output     [6:0] HEX1,
output     [6:0] HEX2,
output     [6:0] HEX3,
//output     [6:0] HEX4,
//output     [6:0] HEX5,

//////////// IR //////////
//input           IRDA_RXD,
//output           IRDA_TXD,

//////////// KEY //////////
input     [3:0] KEY,

//////////// LED //////////
output     [9:0] LEDR,

//////////// PS2 //////////
//inout           PS2_CLK,
//inout           PS2_CLK2,
//inout           PS2_DAT,
//inout           PS2_DAT2,

//////////// SW //////////
input     [9:0] SW,

//////////// Video-In //////////
//input           TD_CLK27,
//input     [7:0] TD_DATA,
//input           TD_HS,
//output           TD_RESET_N,
//input           TD_VS,

//////////// VGA //////////
output           VGA_BLANK_N,
output     [7:0] VGA_B,
output           VGA_CLK,
output     [7:0] VGA_G,
output           VGA_HS,
output     [7:0] VGA_R,
output           VGA_SYNC_N,
output           VGA_VS

//////////// GPIO_0, GPIO_0 connect to GPIO Default //////////
//inout    [35:0] GPIO_0,

//////////// GPIO_1, GPIO_1 connect to GPIO Default //////////
//inout    [35:0] GPIO_1

);



// DONE STANDARD PORT DECLARATION ABOVE
/* HANDLE SIGNALS FOR CIRCUIT */
wire clk;
wire rst;

assign clk = CLOCK_50;
assign rst = KEY[0];



assign LEDR = {5'b0, fsm_state};



wire [17:0] key_bus_in = {15'd0, ~KEY[2], ~KEY[1], 1'b0};
wire [17:0] key_bus_db;

debounce_switches button_debouncer_inst (
    .clk(clk),
    .rst(rst),
    .SW(key_bus_in),
    .SW_db(key_bus_db)
);

wire key1_db = key_bus_db[1];
wire key2_db = key_bus_db[2];


// VGA DRIVER
wire active_pixels; // is on when we're in the active draw space
wire frame_done;
wire [9:0]x; // current x
wire [9:0]y; // current y - 10 bits = 1024 ... a little bit more than we need

/* the 3 signals to set to write to the picture */
reg [14:0] the_vga_draw_frame_write_mem_address;
reg [23:0] the_vga_draw_frame_write_mem_data;
reg the_vga_draw_frame_write_a_pixel;

/* This is the frame driver point that you can write to the draw_frame */
vga_frame_driver my_frame_driver(
.clk(clk),
.rst(rst),

.active_pixels(active_pixels),
.frame_done(frame_done),

.x(x),
.y(y),

.VGA_BLANK_N(VGA_BLANK_N),
.VGA_CLK(VGA_CLK),
.VGA_HS(VGA_HS),
.VGA_SYNC_N(VGA_SYNC_N),
.VGA_VS(VGA_VS),
.VGA_B(),
.VGA_G(),
.VGA_R(),

/* writes to the frame buf - you need to figure out how x and y or other details provide a translation */
.the_vga_draw_frame_write_mem_address(the_vga_draw_frame_write_mem_address),
.the_vga_draw_frame_write_mem_data(the_vga_draw_frame_write_mem_data),
.the_vga_draw_frame_write_a_pixel(the_vga_draw_frame_write_a_pixel)
);

wire [5:0] fsm_p1_top_card;
wire [5:0] fsm_p2_top_card;
wire [2:0] fsm_state;
wire [5:0] fsm_p1_score; 
wire [5:0] fsm_p2_score; 
wire [1:0]      fsm_winner;
 
reg [7:0] RED, GREEN, BLUE;
assign VGA_R = RED;
assign VGA_G = GREEN;
assign VGA_B = BLUE;

parameter CARD_WIDTH  = 10'd64; 
parameter CARD_HEIGHT = 10'd96;



War_FSM game_fsm (
    .clk         (CLOCK_50),
    .rst         (rst),
    .key1_db     (key1_db),
    .key2_db     (key2_db),
    .p1_top_card (fsm_p1_top_card),
    .p2_top_card (fsm_p2_top_card),
    .p1_score    (fsm_p1_score),
    .p2_score    (fsm_p2_score),
    .state       (fsm_state),
    .winner      (fsm_winner)
);




reg [3:0] p1_tens, p1_ones;
reg [3:0] p2_tens, p2_ones;


reg [3:0] seg3_in, seg2_in, seg1_in, seg0_in;
always @(*) begin
    // Player 1 Tens and Ones (Explicitly sized to 6'd)
    if      (fsm_p1_score >= 6'd50) begin p1_tens = 4'd5; p1_ones = fsm_p1_score - 6'd50; end
    else if (fsm_p1_score >= 6'd40) begin p1_tens = 4'd4; p1_ones = fsm_p1_score - 6'd40; end
    else if (fsm_p1_score >= 6'd30) begin p1_tens = 4'd3; p1_ones = fsm_p1_score - 6'd30; end
    else if (fsm_p1_score >= 6'd20) begin p1_tens = 4'd2; p1_ones = fsm_p1_score - 6'd20; end
    else if (fsm_p1_score >= 6'd10) begin p1_tens = 4'd1; p1_ones = fsm_p1_score - 6'd10; end
    else                            begin p1_tens = 4'd0; p1_ones = fsm_p1_score[3:0];     end

    // Player 2 Tens and Ones (Explicitly sized to 6'd)
    if      (fsm_p2_score >= 6'd50) begin p2_tens = 4'd5; p2_ones = fsm_p2_score - 6'd50; end
    else if (fsm_p2_score >= 6'd40) begin p2_tens = 4'd4; p2_ones = fsm_p2_score - 6'd40; end
    else if (fsm_p2_score >= 6'd30) begin p2_tens = 4'd3; p2_ones = fsm_p2_score - 6'd30; end
    else if (fsm_p2_score >= 6'd20) begin p2_tens = 4'd2; p2_ones = fsm_p2_score - 6'd20; end
    else if (fsm_p2_score >= 6'd10) begin p2_tens = 4'd1; p2_ones = fsm_p2_score - 6'd10; end
    else                            begin p2_tens = 4'd0; p2_ones = fsm_p2_score[3:0];     end



// Game Over Mux Overrides
    case (fsm_winner)
        2'b01: begin // Player 1 Wins -> Display "P 1" across HEX1 and HEX0
            seg3_in = 4'b1111; // Blank
            seg2_in = 4'b1111; // Blank
            seg1_in = 4'b1110; // P
            seg0_in = 4'd1;    // 1
        end
        2'b10: begin // Player 2 Wins -> Display "P 2" across HEX3 and HEX2 (or HEX1/HEX0)
            seg3_in = 4'b1110; // P
            seg2_in = 4'd2;    // 2
            seg1_in = 4'b1111; // Blank
            seg0_in = 4'b1111; // Blank
        end
        2'b11: begin // Tie -> Display dashes "-"
            seg3_in = 4'b1111; 
            seg2_in = 4'b1111; 
            seg1_in = 4'b1111; 
            seg0_in = 4'b1111; 
        end
        default: begin // Active Play: Show regular scores
            seg3_in = p2_tens;
            seg2_in = p2_ones;
            seg1_in = p1_tens;
            seg0_in = p1_ones;
        end
    endcase
end
// Displays the score or game-over message based on fsm_winner mux
Seven_Segment seg0 (.in(seg0_in), .out(HEX0));
Seven_Segment seg1 (.in(seg1_in), .out(HEX1));
Seven_Segment seg2 (.in(seg2_in), .out(HEX2));
Seven_Segment seg3 (.in(seg3_in), .out(HEX3));
//player 1 and 2 card boundries

wire draw_p1_card = (x >= 10'd288) && (x < (10'd288 + CARD_WIDTH)) && (y >= 10'd20)  && (y < (10'd20 + CARD_HEIGHT));
wire draw_p2_card = (x >= 10'd288) && (x < (10'd288 + CARD_WIDTH)) && (y >= 10'd364) && (y < (10'd364 + CARD_HEIGHT));

reg [9:0] p1_played_y = 10'd20;  // Starts at deck position
reg [9:0] p2_played_y = 10'd364; // Starts at deck position



wire draw_p1_card_played = (x >= 10'd288) && (x < (10'd288 + CARD_WIDTH)) && (y >= p1_played_y) && (y < (p1_played_y + CARD_HEIGHT));
wire draw_p2_card_played     = (x >= 10'd288) && (x < (10'd288 + CARD_WIDTH)) && (y >= p2_played_y) && (y < (p2_played_y + CARD_HEIGHT));


wire [9:0] card_local_x = x - 10'd288;
wire [9:0] card_local_y = (y >= p1_played_y && y < (p1_played_y + CARD_HEIGHT)) ? (y - p1_played_y) : (y - p2_played_y);

//The left corner of each active card

wire [5:0] active_card = draw_p1_card_played ? fsm_p1_top_card : fsm_p2_top_card;
wire [3:0] card_rank   = active_card[3:0];
wire [1:0] card_suit   = active_card[5:4];










wire in_rank_symbol_box = (card_local_x >= 20 && card_local_x < 32) && 
                          (card_local_y >= 38 && card_local_y < 58);

// Suit box sits to the right of the middle, meeting right at 32 (32 to 43)
wire in_suit_symbol_box = (card_local_x >= 34 && card_local_x < 46) && 
                          (card_local_y >= 38 && card_local_y < 58);

// Relative coordinates matching the new box starting points
wire [3:0] lx      = card_local_x - 20; // 0 to 11 horizontally
wire [4:0] ly      = card_local_y - 38; // 0 to 19 vertically

wire [4:0] lx_suit = card_local_x - 34; // 0 to 11 horizontally
wire [4:0] ly_suit = ly;



// 4. Declare the pixel flag driven by a combinational block
reg is_rank_pixel;
reg is_suit_pixel;

always @(*) begin
    is_rank_pixel = 1'b0; // Default: no pixel drawn
    is_suit_pixel = 1'b0;

    if (in_rank_symbol_box) begin
         
          case (card_rank)
          4'd1: begin // ACE
                
                   is_rank_pixel = 
                  
                   (ly == 0 && lx <= 11) ||  //Top horizontal segment
            		(ly == 10 && lx <= 11) || //Middle horizontal segment
                   
                   (lx == 0 && (ly <= 11 && ly >= 0)) || //Topleft segment
                   (lx == 0 && (ly >= 11 && ly<=19)) || //Bottom left segment
          
                   (lx == 11 && (ly >= 0 && ly<=11)) || // Top right segment
                   (lx == 11 && (ly >= 11 && ly <= 19)); //Bottom right segment
          end
                   
            4'd2: begin // 2
                
                   is_rank_pixel = 
                   (ly == 19 && lx <= 11) || // Bottom horizontal segment
                   (ly == 0 && lx <= 11) ||  //Top horizontal segment
                   (ly == 10 && lx <= 11) || //Middle horizontal segment
              
                   (lx == 0 && (ly >= 11 && ly<=19)) || //Bottom left segment
          
              (lx == 11 && (ly >= 0 && ly<=11));  // Top right segment
            end
                
                   
              4'd3: begin // 3
                
                   is_rank_pixel = 
                   (ly == 19 && lx <= 11) || // Bottom horizontal segment
                   (ly == 0 && lx <= 11) ||  //Top horizontal segment
                   (ly == 10 && lx <= 11) || //Middle horizontal segment
                  
                 
          
                   (lx == 11 && (ly >= 0 && ly<=11)) || // Top right segment
                   (lx == 11 && (ly >= 11 && ly <= 19)); //Bottom right segment
              end
                   
                4'd4: begin // 4
                
                   is_rank_pixel = 
              
          
                   (ly == 10 && lx <= 11) || //Middle horizontal segment
                   (lx == 0 && (ly <= 11 && ly >= 0)) || //Topleft segment
                  
          
                   (lx == 11 && (ly >= 0 && ly<=11)) || // Top right segment
                   (lx == 11 && (ly >= 11 && ly <= 19)); //Bottom right segment
                
                end
                  4'd5: begin // 5
                
                   is_rank_pixel = 
                   (ly == 19 && lx <= 11) || // Bottom horizontal segment
                   (ly == 0 && lx <= 11) ||  //Top horizontal segment
                   (ly == 10 && lx <= 11) || //Middle horizontal segment
                   (lx == 0 && (ly <= 11 && ly >= 0)) || //Topleft segment
                   
          
                  
                   (lx == 11 && (ly >= 11 && ly <= 19)); //Bottom right segment
                  end
                   
                    4'd6: begin // 6
                
                   is_rank_pixel = 
                   (ly == 19 && lx <= 11) || // Bottom horizontal segment
                   (ly == 0 && lx <= 11) ||  //Top horizontal segment
                   (ly == 10 && lx <= 11) || //Middle horizontal segment
                   (lx == 0 && (ly <= 11 && ly >= 0)) || //Topleft segment
                   (lx == 0 && (ly >= 11 && ly<=19)) || //Bottom left segment
          
          
                   (lx == 11 && (ly >= 11 && ly <= 19)); //Bottom right segment
                
                    end
                  4'd7: begin // 7
                
                   is_rank_pixel = 
                 
                   (ly == 0 && lx <= 11) ||  //Top horizontal segment
                  
                   
                  
          
                   (lx == 11 && (ly >= 0 && ly<=11)) || // Top right segment
                   (lx == 11 && (ly >= 11 && ly <= 19)); //Bottom right segment
                
                  end
            
                 4'd8: begin // 8
                
                   is_rank_pixel = 
                   (ly == 19 && lx <= 11) || // Bottom horizontal segment
                   (ly == 0 && lx <= 11) ||  //Top horizontal segment
                   (ly == 10 && lx <= 11) || //Middle horizontal segment
                   (lx == 0 && (ly <= 11 && ly >= 0)) || //Topleft segment
                   (lx == 0 && (ly >= 11 && ly<=19)) || //Bottom left segment
          
                   (lx == 11 && (ly >= 0 && ly<=11)) || // Top right segment
                   (lx == 11 && (ly >= 11 && ly <= 19)); //Bottom right segment
                 end
                   4'd9: begin // 9
                
                   is_rank_pixel = 
                   (ly == 19 && lx <= 11) || // Bottom horizontal segment
                   (ly == 0 && lx <= 11) ||  //Top horizontal segment
                   (ly == 10 && lx <= 11) || //Middle horizontal segment
                   (lx == 0 && (ly <= 11 && ly >= 0)) || //Topleft segment
                   
          
                   (lx == 11 && (ly >= 0 && ly<=11)) || // Top right segment
                   (lx == 11 && (ly >= 11 && ly <= 19)); //Bottom right segment
                
                   end
          
           4'd10: begin // 10
                
                   is_rank_pixel = 
             
             (lx == 0 && ly <= 19) || // "1"
             
                   
              (ly == 19 && (lx <= 11 && lx >= 5)) || // Bottom horizontal segment
               (ly == 0 && lx <= 11 && lx >= 5) ||  //Top horizontal segment
                   
             		
               (lx == 5 && (ly <= 11 && ly >= 0)) || //Topleft segment
               (lx == 5 && (ly >= 11 && ly<=19)) || //Bottom left segment
          
               (lx == 11 && (ly >= 0 && ly<=11)) || // Top right segment
                   (lx == 11 && (ly >= 11 && ly <= 19)); //Bottom right segment
               
               end
          
           4'd11: begin // JACK
                
                   is_rank_pixel = 
                  
                   (ly == 0 && lx <= 11) ||  //Top horizontal segment
             (ly <= 19  && lx == 5)  || //Middle vertical segment
             (ly == 19  && lx <= 5 ); // Bottom left segment 
             
                   
                 end
          
            4'd12: begin // QUEEN
                
                   is_rank_pixel = 
              (ly == 15 && lx <= 11) || // Bottom horizontal segment
                   (ly == 0 && lx <= 11) ||  //Top horizontal segment
             
              (lx == 0 && (ly <= 7 && ly >= 0)) || //Topleft segment
              (lx == 0 && (ly >= 7 && ly<=15)) || //Bottom left segment
          
              (lx == 11 && (ly >= 0 && ly<=7)) || // Top right segment
              (lx == 11 && (ly >= 7 && ly <= 15)) || //Bottom right segment
              
              (lx == 5 && (ly >= 5 && ly <= 19)); //Middle vertical line (stick of the Q)
              
              
                 end
          
          
            4'd13: begin // KING
                
                   is_rank_pixel = 
             
             
              (lx == 0 && (ly <= 19)) || //Left Segment
               ((lx == (10 - ly)) && (ly <= 10)) ||                 // Upper right diagonal
        		((lx == (ly - 10)) && (ly >= 10));                   // Lower right diagonal
             
          
              
              
              
                 end
                   
                    
                    
                    
                    
                    
                
                         
                         
                
            
            
            default: begin
                is_rank_pixel = 1'b0;
            end
        endcase
               end
               
               
               if (in_suit_symbol_box) begin
                 case (card_suit)
          
			 
			 2'b00: begin // Spades
    is_suit_pixel = 
        // 1. Filled triangle pointing up (Apex at ly=0, base expanding down to ly=10)
        (ly_suit <= 10) && 
        (lx_suit >= (6 - (ly_suit >> 1))) && 
        (lx_suit <= (6 + (ly_suit >> 1))) || 
        
        // 2. Centered stem extending downward from the base of the triangle
        (lx_suit >= 5 && lx_suit <= 6 && ly_suit >= 10 && ly_suit <= 18);
end 


   2'b10: begin // Diamonds (Rotated 45-degree square)
        is_suit_pixel = 
            (ly_suit >= 3 && ly_suit <= 17 && lx_suit >= 0 && lx_suit <= 10) && 
            (((lx_suit >= 5) ? (lx_suit - 5) : (5 - lx_suit)) + 
             ((ly_suit >= 10) ? (ly_suit - 10) : (10 - ly_suit)) <= 6);
    end

		  
		  2'b01: begin // Clubs
    is_suit_pixel =
        // 1. Top lobe (Center)
        (ly_suit >= 1 && ly_suit <= 8 && lx_suit >= 4 && lx_suit <= 7) ||
        // 2. Left lobe
        (ly_suit >= 5 && ly_suit <= 12 && lx_suit >= 1 && lx_suit <= 6) ||
        // 3. Right lobe
        (ly_suit >= 5 && ly_suit <= 12 && lx_suit >= 5 && lx_suit <= 10) ||
        // 4. Center body / connecting base triangle
        (ly_suit >= 9 && ly_suit <= 15 && lx_suit >= 4 && lx_suit <= 7) ||
        // 5. Vertical stem at the bottom
        (ly_suit >= 14 && ly_suit <= 19 && lx_suit >= 5 && lx_suit <= 6);

end
2'b11: begin // Hearts (Original diamond base with an extended, deeper top notch)
    is_suit_pixel = 
        // 1. Your original diamond base logic
        ((ly_suit >= 3 && ly_suit <= 17 && lx_suit >= 0 && lx_suit <= 10) && 
         (((lx_suit >= 5) ? (lx_suit - 5) : (5 - lx_suit)) + 
          ((ly_suit >= 10) ? (ly_suit - 10) : (10 - ly_suit)) <= 6))
        && 
        // 2. Extended, deeper upside-down triangle cutout at the top center
        !(ly_suit >= 3 && ly_suit <= 7 && 
          ((ly_suit == 3 && lx_suit >= 3 && lx_suit <= 7) || 
           (ly_suit == 4 && lx_suit >= 4 && lx_suit <= 6) || 
           (ly_suit == 5 && lx_suit >= 4 && lx_suit <= 6) || 
           (ly_suit >= 6 && lx_suit == 5)));
end
                    
                 default: begin
              is_suit_pixel = 1'b0;    
            
          end
                 endcase
               end
            
            
               
               
               end


										 
									

// Target positions for the played cards (sliding outward from decks)
parameter P1_DECK_Y   = 10'd20;
parameter P1_PLAY_Y   = 10'd120; // Slides down/out from P1 deck

parameter P2_DECK_Y   = 10'd364;
parameter P2_PLAY_Y   = 10'd240; // Slides up/out from P2 deck

always @(posedge clk or negedge rst) begin
    if (!rst) begin
        p1_played_y <= P1_DECK_Y;
        p2_played_y <= P2_DECK_Y;
    end else begin
        // Player 1 Card Slide on KEY[1]
        if (key1_db && (p1_played_y < P1_PLAY_Y)) begin
            p1_played_y <= p1_played_y + 1'b1; // Smooth slide downward
        end else if (fsm_state == START) begin
            p1_played_y <= P1_DECK_Y; // Reset position between rounds
        end

        // Player 2 Card Slide on KEY[2]
        if (key2_db && (p2_played_y > P2_PLAY_Y)) begin
            p2_played_y <= p2_played_y - 1'b1; // Smooth slide upward
        end else if (fsm_state == START) begin
            p2_played_y <= P2_DECK_Y; // Reset position between rounds
        end
    end
end



always @(*) begin
    if (!active_pixels) begin
    RED   = 8'h00;
    GREEN = 8'h00;
    BLUE  = 8'h00;
    end
    else if (draw_p1_card_played || draw_p2_card_played) begin
        // Hide symbols if card is uninitialized (6'd63 -> rank 15)
        if ((card_rank != 4'd15) && ((in_rank_symbol_box && is_rank_pixel) || (in_suit_symbol_box && is_suit_pixel))) begin
            if (active_card[5] == 1'b1) begin
                RED = 8'hFF; GREEN = 8'h00; BLUE = 8'h00; // Red (Diamonds = 10, Hearts = 11)
            end else begin
                RED = 8'h00; GREEN = 8'h00; BLUE = 8'h00; // Black (Spades = 00, Clubs = 01)
            end
        end
        else begin
            // White Card Face Background
            RED   = 8'hFF;
            GREEN = 8'hFF;
            BLUE  = 8'hFF;
        end
    end
	 else if (draw_p1_card || draw_p2_card) begin
        // Unplayed Deck Boxes -> Dark Red
        RED   = 8'h8B;
        GREEN = 8'h00;
        BLUE  = 8'h00;
    end
    else begin
        // Solid Green Table Background
        RED   = 8'h28;
        GREEN = 8'h7C;
        BLUE  = 8'h37;
    end
end




























///////////////////////////////////////////////////////////////////////////////////////////////////////////////
reg [15:0]i;
reg [7:0]S;
reg [7:0]NS;
parameter
START = 8'd0,
// W2M is write to memory
W2M_INIT = 8'd1,
W2M_COND = 8'd2,
W2M_INC = 8'd3,
W2M_DONE = 8'd4,
// The RFM = READ_FROM_MEMOERY reading cycles
RFM_INIT_START = 8'd5,
RFM_INIT_WAIT = 8'd6,
RFM_DRAWING = 8'd7,
ERROR = 8'hFF;

parameter MEMORY_SIZE = 16'd19200; // 160*120 // Number of memory spots ... highly reduced since memory is slow
parameter PIXEL_VIRTUAL_SIZE = 16'd4; // Pixels per spot - therefore 4x4 pixels are drawn per memory location

/* ACTUAL VGA RESOLUTION */
parameter VGA_WIDTH = 16'd640;
parameter VGA_HEIGHT = 16'd480;

/* Our reduced RESOLUTION 160 by 120 needs a memory of 19,200 words each 24 bits wide */
parameter VIRTUAL_PIXEL_WIDTH = VGA_WIDTH/PIXEL_VIRTUAL_SIZE; // 160
parameter VIRTUAL_PIXEL_HEIGHT = VGA_HEIGHT/PIXEL_VIRTUAL_SIZE; // 120

/* idx_location stores all the locations in the */
reg [14:0] idx_location;
/* !!!!!!!!!NOTE!!!!!!!
- FLAG logic is a bad way to approach this, but I was lazy - I should implement this as an FSM for the button grabs.  */
reg flag1;
reg flag2;

// Just so I can see the address being calculated
//assign LEDR = idx_location;





always @(posedge clk or negedge rst)
begin
if (rst == 1'b0)
begin
the_vga_draw_frame_write_mem_address <= 15'd0;
the_vga_draw_frame_write_mem_data <= 24'd0;
the_vga_draw_frame_write_a_pixel <= 1'b0;
flag1 <= 1'b0;
flag2 <= 1'b0;
end
else
begin
/* !!!!! NOTE
I use flag logic to cludge this together - a bad idea */
if (KEY[1] == 1'b0 && flag1 == 1'b0)
begin
/* this is the code to write a pixel when KEY[1] is pressed */
the_vga_draw_frame_write_mem_address <= idx_location;
the_vga_draw_frame_write_mem_data <= {SW[7:0], SW[7:0], SW[7:0]};
the_vga_draw_frame_write_a_pixel <= 1'b1;
flag1 <= 1'b1;
end
else if (KEY[1] == 1'b0)
begin
flag1 <= 1'b1;
the_vga_draw_frame_write_a_pixel <= 1'b0;
end
else
begin
flag1 <= 1'b0;
the_vga_draw_frame_write_a_pixel <= 1'b0;
end

/* !!!!! NOTE
I use flag logic to cludge this together - a bad idea */
/* this is the code to increment the idx_location, which is the address to draw the pixel into the frame memory */
if (KEY[2] == 1'b0  && flag2 == 1'b0)
begin
flag2 <= 1'b1;
idx_location <= idx_location + 1'b1;
end
else if (KEY[2] == 1'b1)
begin
flag2 <= 1'b0;
end

end
end

endmodule