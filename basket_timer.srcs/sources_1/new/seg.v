`timescale 1ns / 1ps
module seg #(
    parameter WIDTH = 16,         // 输入数据的位宽 (比如你要显示 0-999，16位足够了)
    parameter SEG_NUM = 4         // 数码管的位数 (考试若是3位就填3，4位就填4)
)(
    input clk,
    input rst_n,
    input [WIDTH-1:0] data_in,    // 要显示的数值
    input enable,                 // 报警状态（用于控制数码管闪烁）
    input blank,                  // 整屏消隐（高有效），用于时间到 0 后闪烁显示
    
    output reg [SEG_NUM-1:0] sm_wei, // 位选 (低电平有效，如 4'b1110 亮第一位)
    output reg [7:0] sm_duan         // 段选 (a,b,c,d,e,f,g,dp)
);

    reg [15:0] scan_cnt;
    always@(posedge clk or negedge rst_n) begin
        if(!rst_n) scan_cnt <= 16'd0;
        else scan_cnt <= scan_cnt + 1'b1;
    end

    wire [2:0] scan_idx = scan_cnt[15:13] % SEG_NUM; 

    reg [3:0] current_num;
    integer i;
    
    always@(*) begin
        current_num = 4'd15; 
        
        for (i = 0; i < SEG_NUM; i = i + 1) begin
            if (scan_idx == i) begin
                current_num = (data_in / (10**i)) % 10;
            end
        end
    end

    reg [7:0] seg_code;
    always@(*)begin
        case(current_num)
            4'd0: seg_code = 8'b00111111;
            4'd1: seg_code = 8'b00000110;
            4'd2: seg_code = 8'b01011011;
            4'd3: seg_code = 8'b01001111;
            4'd4: seg_code = 8'b01100110;
            4'd5: seg_code = 8'b01101101;
            4'd6: seg_code = 8'b01111101;
            4'd7: seg_code = 8'b00000111;
            4'd8: seg_code = 8'b01111111;
            4'd9: seg_code = 8'b01101111;
            default: seg_code = 8'b00000000;  // 熄灭
        endcase
    end

    always@(*)begin
        sm_wei = {SEG_NUM{1'b1}}; // 默认全灭 (高位全1)
        sm_duan = 8'b00000000;
        

        sm_wei = ~(1'b1 << scan_idx); 

        if (blank) begin
            sm_duan = 8'b00000000;      // 整屏熄灭（闪烁的灭阶段）
        end else if (enable && scan_cnt[13]) begin 
            sm_duan = 8'b00000000; 
        end else begin
            sm_duan = seg_code; 
        end
    end

endmodule