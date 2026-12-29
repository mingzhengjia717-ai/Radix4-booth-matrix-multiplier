`timescale 1ns / 1ps

module Matrix_tb();
    reg clk;
    reg rst_n;
    reg [27:0]  A_1_1, A_1_2, A_1_3, A_1_4;
    reg [27:0]  A_2_1, A_2_2, A_2_3, A_2_4;
    reg [27:0]  A_3_1, A_3_2, A_3_3, A_3_4;
    reg [27:0]  A_4_1, A_4_2, A_4_3, A_4_4;
    reg i_valid_inst;
    
    wire [57:0]  C_1_1, C_1_2, C_1_3, C_1_4;
    wire [57:0]  C_2_1, C_2_2, C_2_3, C_2_4;
    wire [57:0]  C_3_1, C_3_2, C_3_3, C_3_4;
    wire [57:0]  C_4_1, C_4_2, C_4_3, C_4_4; 
    wire o_valid_inst;
    
    initial
        begin
        clk = 1'b1;
        rst_n = 1'b1;
        i_valid_inst = 1'b0;

        #50
        rst_n = 1'b1;
        #50
        rst_n = 1'b0;
        #60
        i_valid_inst = 1'b1;       
         A_1_1 = 1; A_1_2 = 1; A_1_3 = 1; A_1_4 = -1;
         A_2_1 = 4; A_2_2 = 2; A_2_3 = 3; A_2_4 = 1;
         A_3_1 = 2; A_3_2 = 4; A_3_3 = 5; A_3_4 = 3;
         A_4_1 = 2; A_4_2 = 2; A_4_3 = 1; A_4_4 = 1;
        #200              
//        rst_n = 1'b1;
//        mult_b = -32'd30;
//        #85
//        mult_b = -32'd40;
//        #85
//        mult_b = -32'd20;
//        #85
//        mult_b = -32'd10;
//        #85
//        mult_b = -32'd0;
//        #85
//        mult_b = -32'd10;
//        #15
//        mult_b = -32'd20;
//        #15
//        mult_b = -32'd10;
//        #15
//        mult_b = -32'd0;
//        #15
//        mult_b = 32'd10;
//        #15
//        mult_b = 32'd20;
//        #15
//        mult_b = 32'd30;        
        //#100
        $stop;
        end
   always #2.5 clk = ~clk;
   always@(posedge clk)
    begin
        if(o_valid_inst)
            i_valid_inst <= 1'b0;
    end    




Matrix_multiplier Matrix_multiplier_inst(
    // 时钟和复位
     .clk(clk),       
     .rst_n(rst_n),     

    // 矩阵 A (输入) - 16 个 28-bit 有符号数
    .A_1_1(A_1_1), .A_1_2(A_1_2), .A_1_3(A_1_3), .A_1_4(A_1_4),
    .A_2_1(A_2_1), .A_2_2(A_2_2), .A_2_3(A_2_3), .A_2_4(A_2_4),
    .A_3_1(A_3_1), .A_3_2(A_3_2), .A_3_3(A_3_3), .A_3_4(A_3_4),
    .A_4_1(A_4_1), .A_4_2(A_4_2), .A_4_3(A_4_3), .A_4_4(A_4_4),

    // 控制信号
    .i_valid(i_valid_inst),   //高电平时开始一次运算
    .o_valid(o_valid_inst),   //完成一次运算后置为1，保持至少20ns

    // 矩阵 C = A * A (输出) - 16 个 58-bit 有符号数
    .C_1_1(C_1_1), .C_1_2(C_1_2), .C_1_3(C_1_3), .C_1_4(C_1_4),
    .C_2_1(C_2_1), .C_2_2(C_2_2), .C_2_3(C_2_3), .C_2_4(C_2_4),
    .C_3_1(C_3_1), .C_3_2(C_3_2), .C_3_3(C_3_3), .C_3_4(C_3_4),
    .C_4_1(C_4_1), .C_4_2(C_4_2), .C_4_3(C_4_3), .C_4_4(C_4_4)
);









endmodule
