/*
 * Tiny Tapeout wrapper for my Assignment 20 traffic light controller (fpga4student based, with my changes).
 * Assignment 22, Talha Ali (ho9759).
 * ui_in[0] = C (farm-road car sensor), ui_in[1] = fast (test mode: 1 s = 4 clocks)
 * uo_out[2:0] = highway light {red, yellow, green}, uo_out[5:3] = farm light {red, yellow, green}
 * uio_out[3:0] = seconds left in the current light (outputs, uio_oe = 0x0F)
 */
`default_nettype none

module tt_um_ali_talha_traffic (
    input  wire [7:0] ui_in,    // Dedicated inputs
    output wire [7:0] uo_out,   // Dedicated outputs
    input  wire [7:0] uio_in,   // IOs: Input path
    output wire [7:0] uio_out,  // IOs: Output path
    output wire [7:0] uio_oe,   // IOs: Enable path (active high: 0=input, 1=output)
    input  wire       ena,      // always 1 when the design is powered, so you can ignore it
    input  wire       clk,      // clock
    input  wire       rst_n     // reset_n - low to reset
);

  wire [2:0] light_highway, light_farm;
  wire [3:0] sec_left;

  traffic_light tl (
      .light_highway(light_highway),
      .light_farm   (light_farm),
      .C            (ui_in[0]),
      .clk          (clk),
      .rst_n        (rst_n),
      .sec_left     (sec_left),
      .fast         (ui_in[1])
  );

  assign uo_out  = {2'b00, light_farm, light_highway};
  assign uio_out = {4'b0000, sec_left};
  assign uio_oe  = 8'b0000_1111;

  // List all unused inputs to prevent warnings
  wire _unused = &{ena, ui_in[7:2], uio_in, 1'b0};

endmodule
