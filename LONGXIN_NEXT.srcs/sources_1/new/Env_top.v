// -*- coding: GB2312 -*-
module Env_top(
    input  wire         clk_50M,            //50MHz 时钟输入
    input  wire         clk_11M0592,        //11.0592MHz 时钟输入（备用，可不用）

    input  wire         clock_btn,          //BTN5手动时钟按钮开关，带消抖电路，按下时为1
    input  wire         reset_btn,          //BTN6手动复位按钮开关，带消抖电路，按下时为1

    input  wire [ 3:0]  touch_btn,          //BTN1~BTN4，按钮开关，按下时为1
    input  wire [31:0]  dip_sw,             //32位拨码开关，拨到"ON"时为1
    output wire [15:0]  leds,               //16位LED，输出时1点亮
    output wire [ 7:0]  dpy0,               //数码管低位信号，包括小数点，输出1点亮
    output wire [ 7:0]  dpy1,               //数码管高位信号，包括小数点，输出1点亮

    //BaseRAM信号
    inout  wire [31:0]  base_ram_data,      //BaseRAM数据，低8位与CPLD串口控制器共享
    output wire [19:0]  base_ram_addr,      //BaseRAM地址
    output wire [3:0]   base_ram_be_n,      //BaseRAM字节使能，低有效。如果不使用字节使能，请保持为0
    output wire         base_ram_ce_n,      //BaseRAM片选，低有效
    output wire         base_ram_oe_n,      //BaseRAM读使能，低有效 
    output wire         base_ram_we_n,      //BaseRAM写使能，低有效

    //ExtRAM信号
    inout  wire [31:0]  ext_ram_data,       //ExtRAM数据
    output wire [19:0]  ext_ram_addr,       //ExtRAM地址
    output wire [ 3:0]  ext_ram_be_n,       //ExtRAM字节使能，低有效。如果不使用字节使能，请保持为0
    output wire         ext_ram_ce_n,       //ExtRAM片选，低有效
    output wire         ext_ram_oe_n,       //ExtRAM读使能，低有效
    output wire         ext_ram_we_n,       //ExtRAM写使能，低有效

    //直连串口信号
    output wire         txd,                //直连串口发送端
    input  wire         rxd                //直连串口接收端
);
    reg  [ 1:0] test_stage; //2'b00:Test Pending      ; 2'b01:Test Running   ; 2'b10:Test Done,timer end
    wire        test_done;
    
    // 计时器
    reg [29:0] timer_cnt;

    parameter IDLE      = 3'b000;
    parameter CALCU     = 3'b001;
    parameter FINISH    = 3'b010;

    reg [2:0] state, next_state;

    always @(posedge clk_50M) begin
        if (reset_btn) begin
            state <= IDLE;
        end else
            state <= next_state;
    end

    always @(*) begin

        next_state = state;

        case (state)
        
            IDLE: begin
                    next_state = CALCU;
            end

            CALCU: begin
                if (test_done || timer_cnt[23]) begin
                    next_state = FINISH;
                end
            end

            FINISH: begin
                next_state = FINISH;
            end

            default: next_state = IDLE;
        endcase
    end

    always @(posedge clk_50M) begin
        if (state == IDLE) begin
            timer_cnt   <= 30'b0;
            test_stage <= 2'b00;

        end else if (state == CALCU) begin
            test_stage <= 2'b01;
            timer_cnt <= timer_cnt + 1'b1;

        end else if (state == FINISH) begin
            test_stage <= 2'b10;
        end
    end

    assign leds[15:0] = timer_cnt[23:8];

    // User模块
    User User_(
        .clk_50M(clk_50M),
        .clk_11M0592(clk_11M0592),
        .clock_btn(clock_btn),
        .reset_btn(reset_btn),
        .touch_btn(touch_btn),
        .dip_sw(dip_sw),
        .leds(),
        .dpy0(dpy0),
        .dpy1(dpy1),
        //BaseRAM
        .base_ram_data(base_ram_data),
        .base_ram_addr(base_ram_addr),
        .base_ram_be_n(base_ram_be_n),
        .base_ram_ce_n(base_ram_ce_n),
        .base_ram_oe_n(base_ram_oe_n),
        .base_ram_we_n(base_ram_we_n),
        //ExtRAM
        .ext_ram_data(ext_ram_data),
        .ext_ram_addr(ext_ram_addr),
        .ext_ram_be_n(ext_ram_be_n),
        .ext_ram_ce_n(ext_ram_ce_n),
        .ext_ram_oe_n(ext_ram_oe_n),
        .ext_ram_we_n(ext_ram_we_n),
        //串口
        .txd(txd),
        .rxd(rxd),
        
        .test_stage(test_stage),
        .test_done(test_done)
    );  

    endmodule