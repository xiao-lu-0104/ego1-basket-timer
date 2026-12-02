`timescale 1ns / 1ps
//按键消抖，高电平为按下
module key_debounce(
    input clk,          //100MHz时钟
    input rst_n,
    input key,
    output reg key_done
    );
    
    parameter MAX_CNT=21'd2000000;  //20ms延时
    
    reg key_r0;
    reg key_r1; //打拍存上次状态
    reg flag;
    wire pedge;
    
    reg [20:0] cnt;
    wire add_cnt;
    wire end_cnt;
    
    //同步
    always@(posedge clk or negedge rst_n)begin
        if(!rst_n)begin
            key_r0 <= 1'b0;
        end
        else
            key_r0 <= key;
    end
    
    //打拍
    always@(posedge clk or negedge rst_n) begin
        if(!rst_n) begin
            key_r1 <= 1'b0;
        end
        else
            key_r1 <= key_r0;
    end
    
    assign pedge = key_r0 & ~key_r1;
    
    always@(posedge clk or negedge rst_n) begin
        if(!rst_n)begin
            flag <= 1'b0;
        end
        else if(pedge)begin
            flag <= 1'b1;
        end
        else if(end_cnt) begin
            flag <= 1'b0;
        end
    end
    
    always@(posedge clk or negedge rst_n) begin
        if(!rst_n)begin
            cnt <= 21'b0;
        end
        
        else if(add_cnt)begin
            if(end_cnt)begin
                cnt <= 21'b0;
            end
            else
                cnt <= cnt + 1;
        end
    end
    
    assign add_cnt = flag;
    assign end_cnt = add_cnt && (cnt == MAX_CNT - 1);
    
    always@(posedge clk or negedge rst_n)begin
        if(!rst_n)begin
            key_done <= 1'b0;
        end
        else if(end_cnt)begin
            key_done <= key_r0;
        end
        else
            key_done <= 1'b0;
    end
    
endmodule
