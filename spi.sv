module clk_div (
  input  logic clk,
  input  logic rst,
  output logic tick_1s
);
  logic [25:0] counter;

  assign tick_1s = (counter == 49_999_999);

  always_ff @(posedge clk) begin
    if (rst || counter == 49_999_999)
      counter <= 0;
    else
      counter <= counter + 1;
  end
endmodule

module seg7_decoder (
  input  logic [3:0] a,
  output logic [6:0] y
);
  logic [6:0] seg_on;

  always_comb begin
    case (a)
      4'd0:    seg_on = 7'b0111111;
      4'd1:    seg_on = 7'b0000110;
      4'd2:    seg_on = 7'b1011011;
      4'd3:    seg_on = 7'b1001111;
      4'd4:    seg_on = 7'b1100110;
      4'd5:    seg_on = 7'b1101101;
      4'd6:    seg_on = 7'b1111101;
      4'd7:    seg_on = 7'b0000111;
      4'd8:    seg_on = 7'b1111111;
      4'd9:    seg_on = 7'b1101111;
      default: seg_on = 7'b0000000;
    endcase
  end

  assign y = ~seg_on;
endmodule


module spi_master #(
  parameter int CLK_FREQ  = 50_000_000,
  parameter int SCLK_FREQ = 1_000_000,
  parameter int WIDTH     = 8
) (
  input  logic             clk,
  input  logic             rst,
  input  logic             start,
  input  logic [WIDTH-1:0] tx_data,
  input  logic             miso,
  output logic [WIDTH-1:0] rx_data,
  output logic             busy,
  output logic             done,
  output logic             sclk,
  output logic             mosi,
  output logic             cs
);
  localparam int CLKS_PER_HALF = CLK_FREQ / (2 * SCLK_FREQ);

  logic [15:0]      half_cnt;
  logic [7:0]       bit_cnt;
  logic [WIDTH-1:0] shift;

  typedef enum logic {
    IDLE,
    TRANSFER
  } state_t;
  state_t state;

  logic miso_bit;

  assign mosi = shift[WIDTH-1];
  assign busy = (state != IDLE);

  always_ff @(posedge clk) begin
    if (rst) begin
      state    <= IDLE;
      cs       <= 1;
      sclk     <= 0;
      done     <= 0;
      shift    <= 0;
      rx_data  <= 0;
      miso_bit <= 0;
      half_cnt <= 0;
      bit_cnt  <= 0;
    end else begin
      case (state)
        IDLE: begin
          done <= 0;
          if (start) begin
            shift    <= tx_data;
            cs       <= 0;
            half_cnt <= 0;
            bit_cnt  <= 0;
            state    <= TRANSFER;
          end
        end

        TRANSFER: begin
          if (half_cnt == CLKS_PER_HALF - 1) begin
            half_cnt <= 0;
            sclk     <= ~sclk;

            if (sclk == 0) begin
              miso_bit <= miso;
            end else begin
              shift <= {shift[WIDTH-2:0], miso_bit};

              if (bit_cnt == WIDTH - 1) begin
                rx_data <= {shift[WIDTH-2:0], miso_bit};
                cs      <= 1;
                done    <= 1;
                state   <= IDLE;
              end else begin
                bit_cnt <= bit_cnt + 1;
              end
            end

          end else begin
            half_cnt <= half_cnt + 1;
          end
        end
      endcase
    end
  end
endmodule

module spi (
  input logic miso,
  input logic clk,
  output logic sclk,
  output logic mosi,
  output logic cs,
  output logic [6:0] seg
);
  
  logic [3:0] por_cnt = 4'd0;
  logic rst;

  always_ff @(posedge clk) begin
    if (por_cnt != 4'hF) 
	 por_cnt <= por_cnt + 1;
  end
  assign rst = (por_cnt != 4'hF);
  
  logic [3:0] counter;
  logic [7:0] rx_data;
  logic       done;
  
  logic tick_1s;
  clk_div u_div (
  .clk(clk),
  .rst(rst),
  .tick_1s(tick_1s)
  );
 
  
  spi_master u_spi (
    .clk(clk),
    .rst(rst),
    .start(tick_1s),
    .tx_data({4'b0000, counter}),
    .miso(miso),
    .rx_data(rx_data),
    .busy(),
    .done(done),
    .sclk(sclk),
    .mosi(mosi),
    .cs(cs)
  );
 
  
always_ff @(posedge clk) begin
  if (rst)
    counter <= 0;
  else if (tick_1s) begin
    if (counter == 9)
      counter <= 0;
    else
      counter <= counter + 1;
  end
end
  
  logic [3:0] digit;

always_ff @(posedge clk) begin
  if (rst)
    digit <= 0;
  else if (done)
    digit <= rx_data[3:0];
end
  
  seg7_decoder u_seg (
    .a(digit),
    .y(seg)
  );
  
endmodule