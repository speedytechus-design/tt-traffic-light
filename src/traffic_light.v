// Traffic light controller - based on fpga4student.com
// Source: https://www.fpga4student.com/2016/11/verilog-code-for-traffic-light-system.html
// Our changes to the original (A20, ho9759):
//  1. Minimum highway green (MIN_GREEN seconds). In the original, a car that stays on the
//     farm-road sensor makes the highway green last only ONE clock cycle. Now the highway
//     stays green for at least MIN_GREEN seconds before it can go to yellow.
//  2. Countdown output sec_left: seconds left in the current light (0 = highway green with
//     no time limit, waiting for a car). The Basys 3 top level shows it on the display.
//  3. All registers use the active-low reset (the original relied on "=0" initial values,
//     which a real chip does not have), and the delay counter is 4 bits instead of 28.
//  4. The 1 s timer restarts on every light change, so each light lasts exactly its
//     time (in the original the first second of a light could be cut short).
//  5. The 1 s clock-enable count is a parameter (ONE_SEC): 9,999,999 for the 10 MHz Tiny Tapeout
//     clock (A22), 99,999,999 for the 100 MHz Basys 3.
//  6. (A22) Input fast = 1 makes the 1 s tick every 4 clocks, for the cocotb test and bench checks.
module traffic_light(light_highway, light_farm, C, clk, rst_n, sec_left, fast);
parameter HGRE_FRED=2'b00, // Highway green and farm red
HYEL_FRED = 2'b01,// Highway yellow and farm red
HRED_FGRE=2'b10,// Highway red and farm green
HRED_FYEL=2'b11;// Highway red and farm yellow
parameter ONE_SEC = 9999999; // 10 MHz Tiny Tapeout clock -> 1 s (A22)
parameter MIN_GREEN = 5; // NEW: minimum highway green time in seconds
input C, // sensor
clk, // clock
rst_n, // reset active low
fast; // A22: test mode, 1 s tick every 4 clocks
output reg[2:0] light_highway, light_farm; // output of lights
output reg[3:0] sec_left; // NEW: seconds left in the current light
reg[27:0] count;
wire [27:0] sec_limit = fast ? 28'd3 : ONE_SEC; // A22
reg[3:0] count_delay, green_sec;
reg delay10s, delay3s1, delay3s2, RED_count_en, YELLOW_count_en1, YELLOW_count_en2;
wire clk_enable; // clock enable signal for 1s
wire green_done = (green_sec >= MIN_GREEN); // NEW: minimum green time has passed
reg[1:0] state, next_state;
// next state
always @(posedge clk or negedge rst_n)
begin
if(~rst_n)
state <= 2'b00;
else
state <= next_state;
end
// FSM
always @(*)
begin
case(state)
HGRE_FRED: begin // Green on highway and red on farm way
RED_count_en=0;
YELLOW_count_en1=0;
YELLOW_count_en2=0;
light_highway = 3'b001;
light_farm = 3'b100;
if(C && green_done) next_state = HYEL_FRED; // NEW: wait for the minimum green
else next_state =HGRE_FRED;
end
HYEL_FRED: begin// yellow on highway and red on farm way
light_highway = 3'b010;
light_farm = 3'b100;
RED_count_en=0;
YELLOW_count_en1=1;
YELLOW_count_en2=0;
if(delay3s1) next_state = HRED_FGRE;
else next_state = HYEL_FRED;
end
HRED_FGRE: begin// red on highway and green on farm way
light_highway = 3'b100;
light_farm = 3'b001;
RED_count_en=1;
YELLOW_count_en1=0;
YELLOW_count_en2=0;
if(delay10s) next_state = HRED_FYEL;
else next_state =HRED_FGRE;
end
HRED_FYEL:begin// red on highway and yellow on farm way
light_highway = 3'b100;
light_farm = 3'b010;
RED_count_en=0;
YELLOW_count_en1=0;
YELLOW_count_en2=1;
if(delay3s2) next_state = HGRE_FRED;
else next_state =HRED_FYEL;
end
default: begin
RED_count_en=0; YELLOW_count_en1=0; YELLOW_count_en2=0;
light_highway = 3'b100; light_farm = 3'b100;
next_state = HGRE_FRED;
end
endcase
end
// create red and yellow delay counts
always @(posedge clk or negedge rst_n)
begin
if(~rst_n) begin
count_delay <= 0; delay10s <= 0; delay3s1 <= 0; delay3s2 <= 0;
end
else if(clk_enable==1) begin
if(RED_count_en||YELLOW_count_en1||YELLOW_count_en2)
count_delay <=count_delay + 1;
if((count_delay == 9)&&RED_count_en)
begin
delay10s<=1;
delay3s1<=0;
delay3s2<=0;
count_delay<=0;
end
else if((count_delay == 2)&&YELLOW_count_en1)
begin
delay10s<=0;
delay3s1<=1;
delay3s2<=0;
count_delay<=0;
end
else if((count_delay == 2)&&YELLOW_count_en2)
begin
delay10s<=0;
delay3s1<=0;
delay3s2<=1;
count_delay<=0;
end
else
begin
delay10s<=0;
delay3s1<=0;
delay3s2<=0;
end
end
end
// NEW: count the seconds of highway green (stops at MIN_GREEN)
always @(posedge clk or negedge rst_n)
begin
if(~rst_n)
green_sec <= 0;
else if(state != HGRE_FRED)
green_sec <= 0;
else if(clk_enable && !green_done)
green_sec <= green_sec + 1;
end
// NEW: seconds left in the current light, for the countdown display
always @(*)
begin
case(state)
HGRE_FRED: sec_left = green_done ? 4'd0 : MIN_GREEN - green_sec;
HYEL_FRED: sec_left = delay3s1 ? 4'd1 : 4'd3 - count_delay;
HRED_FGRE: sec_left = delay10s ? 4'd1 : 4'd10 - count_delay;
default:   sec_left = delay3s2 ? 4'd1 : 4'd3 - count_delay;
endcase
end
// create 1s clock enable
always @(posedge clk or negedge rst_n)
begin
if(~rst_n)
count <= 0;
else if(count == sec_limit || state != next_state) // NEW: restart the 1 s timer on a light change
count <= 0;
else
count <= count + 1;
end
assign clk_enable = count==sec_limit ? 1: 0;
endmodule
