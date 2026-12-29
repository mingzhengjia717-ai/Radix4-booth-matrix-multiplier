// -*- coding: GB2312 -*-
`default_nettype none

module User(
    input  wire         clk_50M,           //50MHz 时钟输入
    input  wire         clk_11M0592,       //11.0592MHz 时钟输入（备用，可不用）

    input  wire         clock_btn,         //BTN5手动时钟按钮开关，带消抖电路，按下时为1
    input  wire         reset_btn,         //BTN6手动复位按钮开关，带消抖电路，按下时为1

    input  wire [ 3:0]  touch_btn,  //BTN1~BTN4，按钮开关，按下时为1
    input  wire [31:0]  dip_sw,     //32位拨码开关，拨到"ON"时为1
    output wire [15:0]  leds,       //16位LED，输出时1点亮
    output wire [ 7:0]  dpy0,       //数码管低位信号，包括小数点，输出1点亮
    output wire [ 7:0]  dpy1,       //数码管高位信号，包括小数点，输出1点亮

    //BaseRAM信号
    inout  wire [31:0]  base_ram_data,  //BaseRAM数据，低8位与CPLD串口控制器共享
    output wire [19:0]  base_ram_addr, //BaseRAM地址
    output wire [ 3:0]  base_ram_be_n,  //BaseRAM字节使能，低有效。如果不使用字节使能，请保持为0
    output wire         base_ram_ce_n,       //BaseRAM片选，低有效
    output wire         base_ram_oe_n,       //BaseRAM读使能，低有效
    output wire         base_ram_we_n,       //BaseRAM写使能，低有效

    //ExtRAM信号
    inout  wire [31:0]  ext_ram_data,  //ExtRAM数据
    output wire [19:0]  ext_ram_addr, //ExtRAM地址
    output wire [ 3:0]  ext_ram_be_n,  //ExtRAM字节使能，低有效。如果不使用字节使能，请保持为0
    output wire         ext_ram_ce_n,       //ExtRAM片选，低有效
    output wire         ext_ram_oe_n,       //ExtRAM读使能，低有效
    output wire         ext_ram_we_n,       //ExtRAM写使能，低有效

    //直连串口信号
    output wire         txd,  //直连串口发送端
    input  wire         rxd,  //直连串口接收端
    input  wire [ 1:0]  test_stage,    //2'b00:Test Pending      ; 2'b01:Test Running   ; 2'b10:Test Done,timer end
    output  wire        test_done      //1'b1: Calculate Done
);
    // 示例信号定义
    wire        req_base_ram;
    wire        wr_base_ram;
    wire [31:0] addr_base_ram;
    wire        addr_ok_base_ram; 
    wire        data_ok_base_ram; 
    wire [31:0] rdata_base_ram; 
    wire [31:0] wdata_base_ram;

    wire        req_ext_ram;
    wire [31:0] addr_ext_ram;
    wire        addr_ok_ext_ram; 
    wire        data_ok_ext_ram; 
    wire [31:0] wdata_ext_ram;



//wire locked,clk_85M;
// pll_example clk_gen
//   (
//    // Clock out ports
//    .clk_out1(clk_85M),     // output clk_out1
//    // Status and control signals
//    .reset(reset_btn), // input reset
//    .locked(locked),       // output locked
//   // Clock in ports
//    .clk_in1(clk_50M));      // input clk_in1
//wire  rst_n;
//assign rst_n = reset_btn | (~locked);   
    
    // PLL分频示例
    // wire locked, clk_100M;
    // pll_example clock_gen 
    // (
    //     // Clock in ports
    //     .clk_in1(clk_50M),  // 外部时钟输入
    //     // Clock out ports
    //     .clk_out1(clk_100M), // 时钟输出1，频率在IP配置界面中设置
    //     // Status and control signals
    //     .reset(reset_btn), // PLL复位输入
    //     .locked(locked)    // PLL锁定指示输出，"1"表示时钟稳定，
    //                        // 后级电路复位信号应当由它生成
    //成weiwa
    // );


    sram_ctrl33 base_ram_ctrl(
        .clk             (clk_50M        ),
        .req             (req_base_ram   ),
        .wr              (1'b0           ),
        .size            (2'b10          ),
        .wstrb           (4'b0000        ),

        //from / to Upper
        .address_input   (addr_base_ram  ),
        .data_fsm_to_sram(               ),
        .addr_ok         (addr_ok_base_ram),
        .data_ok         (data_ok_base_ram),
        .data_sram_to_fsm(rdata_base_ram ),

        //to sram
        .address_to_sram_output(base_ram_addr),
        .we_to_sram_output(base_ram_we_n),
        .oe_to_sram_output(base_ram_oe_n),
        .ce_to_sram_output(base_ram_ce_n),
        .be_to_sram_output(base_ram_be_n),
        .data_from_to_sram_input_output(base_ram_data),

        .busy_signal_output()
    );

    sram_ctrl33 ext_ram_ctrl(
        .clk             (clk_50M        ),
        .req             (req_ext_ram    ),
        .wr              (1'b1           ),
        .size            (2'b10          ),
        .wstrb           (4'b0000        ),

        //from / to Upper
        .address_input   (addr_ext_ram   ),
        .data_fsm_to_sram(wdata_ext_ram  ),
        .addr_ok         (addr_ok_ext_ram),
        .data_ok         (data_ok_ext_ram),
        .data_sram_to_fsm(               ),

        //to sram
        .address_to_sram_output(ext_ram_addr),
        .we_to_sram_output(ext_ram_we_n),
        .oe_to_sram_output(ext_ram_oe_n),
        .ce_to_sram_output(ext_ram_ce_n),
        .be_to_sram_output(ext_ram_be_n),
        .data_from_to_sram_input_output(ext_ram_data),
        .busy_signal_output()
    );

    Matrix_ctrl_1 Matrix_ctrl_inst(
        .clk                (clk_50M    ),
        .reset              (reset_btn  ),

        .req_base_ram       (req_base_ram       ),
        .addr_base_ram      (addr_base_ram      ),
        .rdata_base_ram     (rdata_base_ram     ),  //read baseram only
        .addr_ok_base_ram   (addr_ok_base_ram   ),
        .data_ok_base_ram   (data_ok_base_ram   ),

        .req_ext_ram        (req_ext_ram        ),
        .addr_ext_ram       (addr_ext_ram       ),
        .wdata_ext_ram      (wdata_ext_ram      ),  //write extram only
        .addr_ok_ext_ram    (addr_ok_ext_ram    ),
        .data_ok_ext_ram    (data_ok_ext_ram    ),

        .test_stage        (test_stage       ),
        .test_done         (test_done        )
    );

endmodule
