# 多功能篮球比赛 24 秒计时器

> **南京邮电大学（NJUPT）电子设计创新实验 B** —— 单片机 / 嵌入式期末模拟练习题
>
> 目标平台：Xilinx Artix-7 **EGo1**（XC7A35T-1CSG324C）· 纯 Verilog RTL · 100 MHz · 不依赖任何 IP 核

## 一、题目需求

> 以下题干为个人凭记忆整理的版本，非官方原文，仅作题目背景参考。
>
> 你需要设计一个用于篮球比赛的 24 秒倒计时与比赛计时系统。
>
> **基础显示**：使用数码管显示时间。默认显示 24 秒（倒计时模式）。
>
> **按键控制**：
> - 按键 1（Start/Pause）：启动 / 暂停倒计时。
> - 按键 2（Reset）：复位，时间恢复为 24 秒，并进入暂停状态。
> - 按键 3（Mode）：切换模式（24 秒倒计时模式 <-> 常规比赛计时模式 0-99 秒正向计数）。
>
> **事件触发（重点）**：
> - 倒计时模式下，当时间小于等于 5 秒时，LED1（或蜂鸣器）以 1 Hz 频率闪烁（提示即将超时）。
> - 当时间减到 0 秒时，系统自动停止，LED1 常亮，数码管闪烁显示 "00"。

## 二、实现状态

| 需求 | 本工程实现 | 状态 |
| --- | --- | --- |
| 数码管显示时间，默认 24 秒倒计时 | `seg.v` 两位动态扫描，复位值 24 | ✅ |
| 按键 1 Start/Pause | S1（`sp_in`）暂停 / 继续 | ✅ |
| 按键 2 Reset → 24 秒并进入暂停 | 目前由 SW0 拨码开关做异步复位，复位后直接进入 START_24（运行态） | ⚠️ 待补齐 |
| 按键 3 Mode 切换 | S3（`mode_change_in`）24 秒倒计时 ↔ 0-99 秒正计时 | ✅ |
| ≤5 秒 LED 1 Hz 闪烁 | EMERGENCY 状态下 D0 每 0.5 s 翻转一次 | ✅ |
| 减到 0 自动停止 | 进入 STOP 状态，不再计时 | ✅ |
| 减到 0 时 LED1 常亮 | STOP 状态下 `led_r` 强制置 1 | ✅ |
| 减到 0 时数码管闪烁 "00" | STOP 状态下用 0.5 s 翻转标志驱动 `blank` 整屏消隐 | ✅ |

> 题面要求 3 个独立按键；当前硬件上实际使用 S1、S3 两个按键，外加 SW0 拨码开关作为复位输入。

## 三、功能说明

| 操作 | 效果 |
| --- | --- |
| 上电 / 复位 | 进入 24 秒倒计时模式，数码管显示 24 |
| 按 S3（`mode_change_in`） | 在 24 秒倒计时与 99 秒正计时之间切换 |
| 按 S1（`sp_in`） | 暂停 / 继续；在 STOP 状态下按下则重新开始 24 秒 |
| 倒计时至 5 秒 | 进入 EMERGENCY 报警态，LED D0 以约 1 Hz 闪烁 |
| 倒计时至 0 | 进入 STOP 状态并停住，LED1 常亮，数码管以约 1 Hz 闪烁显示 00 |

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

## 四、文件结构

```
basket_timer.xpr                          Vivado 工程（可直接打开）
basket_timer.srcs/
  sources_1/new/
    basket_timer.v                        顶层：状态机、1s/0.5s 分频、倒计时、LED 驱动
    seg.v                                七段数码管动态扫描（参数化位宽 / 位数）
    key_debounce.v                        按键消抖（20 ms）
  sim_1/new/
    tb_basket_timer.v                     仿真测试平台
  constrs_1/new/
    basket_timer.xdc                      EGo1 引脚约束
```

## 五、引脚分配（EGo1）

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

## 六、复现步骤

1. Vivado 新建工程，器件选择 `xc7a35tcsg324-1`（EGo1 为 -1 速度等级）。
2. 添加 `basket_timer.srcs/sources_1/new/` 下三个源文件，顶层设为 `basket_timer`。
3. 添加 `basket_timer.srcs/constrs_1/new/basket_timer.xdc`。
4. 综合 → 实现 → 生成比特流 → 下载。

如需仿真，把 `basket_timer.srcs/sim_1/new/tb_basket_timer.v` 添加为仿真顶层即可。

## 七、实现要点

- **分频**：`clk_cnt` 计满 100 000 000 产生 1 s 单周期脉冲 `tick_1s`，`clk_05_cnt` 计满 50 000 000 产生 0.5 s 脉冲 `tick_05s`。
- **LED 闪烁**：不能直接把单周期脉冲接到 LED（10 ns 的高电平肉眼不可见），必须用寄存器在 `tick_05s` 时翻转。
- **数码管扫描**：`scan_cnt[15:13]` 作为扫描索引，`SEG_NUM` 为显示位数；位选为独热码，段码为共阴编码。
- **按键消抖**：检测上升沿后启动 20 ms 计数，计数结束输出一个时钟周期的 `key_done` 脉冲。
- **报警区间判断**：`timer_up_flag = (state == START_24) && (timer_cnt <= 5)`，置 1 时状态机跳转 EMERGENCY。
- **数码管闪烁**：`seg.v` 的 `blank` 为高时整帧消隐（所有扫描位都不输出段码）；若只消隐当前扫描位，屏幕会变成"半亮"而不是闪烁。
- **STOP 状态指示**：`led_r` 在 STOP 下强制置 1（常亮），`blank` 由 0.5 s 翻转标志驱动（00 闪烁）。

## License

MIT
