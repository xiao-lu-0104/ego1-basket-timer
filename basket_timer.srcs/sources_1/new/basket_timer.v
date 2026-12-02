`timescale 1ns / 1ps
module basket_timer(
    input clk,
    input rst_n,
    input sp_in,
    input mode_change_in,
    output led,
    output [1:0]sm_wei,
    output [7:0]sm_duan
    );
    
    reg [2:0]last_state;
    reg [2:0]state;
    reg [2:0]next_state;
    reg [6:0]timer_cnt;     //max:99
    reg [26:0]clk_cnt;
    reg [25:0]clk_05_cnt;
    reg led_r;
    reg blink;              // 0.5s 翻转标志，用于 STOP 状态数码管闪烁

    parameter START_24=3'd0, START_99 = 3'd1, PAUSE=3'd2, EMERGENCY=3'd3, STOP=3'd4;

    wire tick_1s;  
    wire tick_05s; 
    wire timer_up_flag;
    wire sp;
    wire mode_change;
    
    key_debounce key_debounce_sp(
        .clk(clk),
        .rst_n(rst_n),
        .key(sp_in),
        .key_done(sp)
    );

    key_debounce key_debounce_mode_change(
        .clk(clk),
        .rst_n(rst_n),
        .key(mode_change_in),
        .key_done(mode_change)
    );    
    
    seg #(
        .WIDTH(7),
        .SEG_NUM(2)
    )seg_inst(
        .clk(clk),
        .rst_n(rst_n),
        .data_in(timer_cnt),
        .enable(timer_up_flag),
        .blank((state == STOP) && blink),   // 时间到 0：整屏 0.5s 闪烁
        .sm_wei(sm_wei),
        .sm_duan(sm_duan)
    );
    
    //状态
    assign timer_up_flag = (state == START_24) && (timer_cnt <= 5);
    //状态机复位
    always@(posedge clk or negedge rst_n)begin
        if(!rst_n)begin
            state <= START_24;
            last_state <= START_24;
        end
        else begin
            state <= next_state;
            if(state == START_24 || state == START_99)
                last_state <= state;
        end
    end
    
    //状态转移
    always@(*) begin
        case(state)
            START_24:begin
                if(sp)
                    next_state = PAUSE;
                else if(mode_change)
                    next_state = START_99;
                else if(timer_up_flag)
                    next_state = EMERGENCY;
                else if(timer_cnt == 0)
                    next_state = STOP;
                else
                    next_state = START_24;
            end
            START_99:begin
                if(sp)
                    next_state = PAUSE;
                else if(mode_change)
                    next_state = START_24;
                else if(timer_cnt == 99)
                    next_state = STOP;
                else
                    next_state = START_99;
            end
            PAUSE:begin
                if(sp)
                    next_state = last_state;
                else
                    next_state = PAUSE;
            end
            EMERGENCY:begin
                if(sp)
                    next_state = PAUSE;
                else if(mode_change)
                    next_state = (last_state == START_24) ? START_99 : START_24;
                else if(timer_cnt == 0)
                    next_state = STOP;
                else 
                    next_state = EMERGENCY;
            end
            STOP:begin
                if(sp)
                    next_state = START_24;
                else
                    next_state = STOP;
            end
        endcase
    end
    
    // EMERGENCY：1Hz 闪烁；STOP（时间到 0）：常亮；其余状态：熄灭
    always@(posedge clk or negedge rst_n)begin
        if(!rst_n)
            led_r <= 1'b0;
        else if(state == STOP)
            led_r <= 1'b1;
        else if(state != EMERGENCY)
            led_r <= 1'b0;
        else if(tick_05s)
            led_r <= ~led_r;
    end
    assign led = led_r;

    // 0.5s 翻转标志（数码管闪烁用）
    always@(posedge clk or negedge rst_n)begin
        if(!rst_n)
            blink <= 1'b0;
        else if(tick_05s)
            blink <= ~blink;
    end
    
    //1s时钟脉冲
    always@(posedge clk or negedge rst_n)begin
        if(!rst_n)
            clk_cnt <= 27'd0;
        else if(clk_cnt == 27'd99_999_999)begin
            clk_cnt <= 27'd0;
        end
        else
            clk_cnt <= clk_cnt + 1;
    end
    
    assign tick_1s = (clk_cnt == 27'd99_999_999);
    //0.5s时钟脉冲
    always@(posedge clk or negedge rst_n)begin
        if(!rst_n)
            clk_05_cnt <= 26'd0;
        else if(clk_05_cnt == 26'd49_999_999)begin
            clk_05_cnt <= 26'd0;
        end
        else
            clk_05_cnt <= clk_05_cnt + 1;
    end
    
    assign tick_05s = (clk_05_cnt == 26'd49_999_999);    
    //计数器
    always@(posedge clk or negedge rst_n)begin
        if(!rst_n)
            timer_cnt <= 7'd24;
        else if(mode_change)begin
            if(next_state == START_24)
                timer_cnt <= 7'd24;
            else if(next_state == START_99)
                timer_cnt <= 7'd0;
        end
        else if(state == STOP && sp)
            timer_cnt <= 7'd24;
        else if(tick_1s)begin
            case(state)
                START_24:
                    timer_cnt <= timer_cnt - 1;
                EMERGENCY:
                    timer_cnt <= timer_cnt - 1;
                START_99:
                    timer_cnt <= timer_cnt + 1;
            endcase
        end
    end

endmodule
