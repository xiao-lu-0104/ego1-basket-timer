`timescale 1ns / 1ps
module tb_basket_timer();

    reg clk;
    reg rst_n;
    reg sp_in;
    reg mode_change_in;
    wire led;
    wire [1:0] sm_wei;
    wire [7:0] sm_duan;

    // 例化你的顶层模块
    basket_timer uut(
        .clk(clk),
        .rst_n(rst_n),
        .sp_in(sp_in),
        .mode_change_in(mode_change_in),
        .led(led),
        .sm_wei(sm_wei),
        .sm_duan(sm_duan)
    );

    // 产生 100MHz 时钟 (周期 10ns)
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    // 模拟按键按下的任务 (给一个高电平脉冲)
    task press_key;
        output reg key_sig;
        begin
            key_sig = 1;
            #100; // 持续 100ns
            key_sig = 0;
            #1000; // 等待一会再按
        end
    endtask

    // 测试流程
    initial begin
        // 1. 初始化
        rst_n = 0;
        sp_in = 0;
        mode_change_in = 0;
        #100;
        rst_n = 1; // 释放复位
        #100;

        // 2. 测试模式切换 (24秒 -> 99秒)
        press_key(mode_change_in);
        #2000;
        press_key(mode_change_in); // 切回24秒

        // 3. 测试暂停/恢复
        press_key(sp_in); // 暂停
        #2000;
        press_key(sp_in); // 恢复

        // 4. 等待倒计时归零 (为了仿真快，这里等待较长时间)
        // 注意：因为代码里 1秒 是 100_000_000 次时钟，
        // 仿真如果真等 24 秒，电脑会跑很久。
        // 考试时你可以把代码里的 99_999_999 临时改成 99 或 999 跑仿真！
        #5000000; 
        
        $stop; // 停止仿真
    end

endmodule