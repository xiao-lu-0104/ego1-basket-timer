# EGo1 篮球比赛计时器（Basketball Timer）

基于 **Xilinx Artix-7（EGo1 开发板，XC7A35T-1CSG324C）** 的篮球比赛计时器，纯 Verilog RTL 实现，不依赖任何 IP 核。

- 100 MHz 系统时钟
- 两位七段数码管显示
- 24 秒进攻计时 / 99 秒总计时两种模式
- 暂停 / 继续
- 最后 5 秒 LED 闪烁报警

## 功能说明

| 操作 | 效果 |
| --- | --- |
| 上电 / 复位 | 进入 24 秒倒计时模式，数码管显示 24 |
| 按 S3（`mode_change_in`） | 在 24 秒倒计时与 99 秒正计时之间切换 |
| 按 S1（`sp_in`） | 暂停 / 继续；在 STOP 状态下按下则重新开始 24 秒 |
| 倒计时至 5 秒 | 进入 EMERGENCY 报警态，LED D0 以约 1 Hz 闪烁 |
| 倒计时至 0 | 进入 STOP 状态并停住 |

### 状态机

```mermaid
stateDiagram-v2
    [*] --> START_24
    START_24 --> PAUSE: sp
    START_24 --> START_99: mode_change
    START_24 --> EMERGENCY: timer_cnt <= 5
    START_24 --> STOP: timer_cnt == 0
    START_99 --> PAUSE: sp
    START_99 --> START_24: mode_change
    START_99 --> STOP: timer_cnt == 99
    PAUSE --> START_24: sp (last_state)
    PAUSE --> START_99: sp (last_state)
    EMERGENCY --> PAUSE: sp
    EMERGENCY --> START_24: mode_change
    EMERGENCY --> STOP: timer_cnt == 0
    STOP --> START_24: sp
```

## 文件结构

```
rtl/
  basket_timer.v      顶层：状态机、1s/0.5s 分频、倒计时、LED 驱动
  seg.v               七段数码管动态扫描显示（参数化位宽与位数）
  key_debounce.v      按键消抖（20 ms）
sim/
  tb_basket_timer.v   仿真测试平台
constrs/
  basket_timer.xdc    EGo1 引脚约束
```

## 引脚分配（EGo1）

| 端口 | 引脚 | 板载资源 | 说明 |
| --- | --- | --- | --- |
| `clk` | P17 | SYS_CLK | 100 MHz |
| `rst_n` | P5 | SW0 拨码开关 | 低电平复位 |
| `sp_in` | R17 | S1 按键 | 默认低电平，按下为高 |
| `mode_change_in` | V1 | S3 按键 | 默认低电平，按下为高 |
| `led` | F6 | D0 LED | 高电平点亮 |
| `sm_duan[0]` | B4 | 段 a | |
| `sm_duan[1]` | A4 | 段 b | |
| `sm_duan[2]` | A3 | 段 c | |
| `sm_duan[3]` | B1 | 段 d | |
| `sm_duan[4]` | A1 | 段 e | |
| `sm_duan[5]` | B3 | 段 f | |
| `sm_duan[6]` | B2 | 段 g | |
| `sm_duan[7]` | D5 | 段 dp | |
| `sm_wei[0]` | G2 | LED_BIT1 | 共阴极数码管位选，高电平有效 |
| `sm_wei[1]` | C2 | LED_BIT2 | 共阴极数码管位选，高电平有效 |

> EGo1 的通用按键默认为低电平、按下输出高电平；LED 高电平点亮；数码管为共阴极，段选与位选均由 FPGA 输出高电平驱动。

## 复现步骤

1. Vivado 新建工程，器件选择 `xc7a35tcsg324-1`（EGo1 为 -1 速度等级）。
2. 添加 `rtl/` 下三个源文件，顶层设为 `basket_timer`。
3. 添加 `constrs/basket_timer.xdc`。
4. 综合 → 实现 → 生成比特流 → 下载。

如需仿真，添加 `sim/tb_basket_timer.v` 作为仿真顶层即可。

## 实现要点

- **分频**：`clk_cnt` 计满 100 000 000 产生 1 s 单周期脉冲 `tick_1s`，`clk_05_cnt` 计满 50 000 000 产生 0.5 s 脉冲 `tick_05s`。
- **LED 闪烁**：不能直接把单周期脉冲接到 LED（10 ns 的高电平肉眼不可见），必须用寄存器在 `tick_05s` 时翻转。
- **数码管扫描**：`scan_cnt[15:13]` 作为扫描索引，`SEG_NUM` 为显示位数；位选为独热码，段码为共阴编码。
- **按键消抖**：检测上升沿后启动 20 ms 计数，计数结束输出一个时钟周期的 `key_done` 脉冲。

## License

MIT
