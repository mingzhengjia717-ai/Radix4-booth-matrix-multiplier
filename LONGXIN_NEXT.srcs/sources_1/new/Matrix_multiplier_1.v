module Matrix_multiplier_1 (
    // 时钟和复位
    input wire         clk,       
    input wire         rst,     

    // 矩阵 A (输入) - 16 个 28-bit 有符号数
    input wire [27:0]  A_1_1, A_1_2, A_1_3, A_1_4,
    input wire [27:0]  A_2_1, A_2_2, A_2_3, A_2_4,
    input wire [27:0]  A_3_1, A_3_2, A_3_3, A_3_4,
    input wire [27:0]  A_4_1, A_4_2, A_4_3, A_4_4,

    // 控制信号
    //input wire         i_valid,   //高电平时开始一次运算
    //output reg         o_valid,   //完成一次运算后置为1，保持至少20ns


    ///自定义控制信号
    input wire        C_1_1_Calcu_Start,
    output reg        C_1_1_Calcu_finsh,
    input wire        C_1_2_Calcu_Start,
    output reg        C_1_2_Calcu_finsh,
    input wire        C_1_3_Calcu_Start,
    output reg        C_1_3_Calcu_finsh,
    input wire        C_Others_Calcu_Start,
    output reg        C_Others_Calcu_finsh,

    // 矩阵 C = A * A (输出) - 16 个 58-bit 有符号数
    output reg [57:0]  C_1_1, C_1_2, C_1_3, C_1_4,
    output reg [57:0]  C_2_1, C_2_2, C_2_3, C_2_4,
    output reg [57:0]  C_3_1, C_3_2, C_3_3, C_3_4,
    output reg [57:0]  C_4_1, C_4_2, C_4_3, C_4_4
);

    // 矩阵乘法公式: C[i][j] = sum(A[i][k] * A[k][j]) for k = 1 to 4
    // 乘积 (28b * 28b) 是 56 位。
    // 4 个 56 位数相加需要 56 + 2 = 58 位来防止溢出。

//定义每个矩阵元素的相反数
wire [27:0]A_1_1_i, A_1_2_i, A_1_3_i, A_1_4_i;
wire [27:0]A_2_1_i, A_2_2_i, A_2_3_i, A_2_4_i;
wire [27:0]A_3_1_i, A_3_2_i, A_3_3_i, A_3_4_i;
wire [27:0]A_4_1_i, A_4_2_i, A_4_3_i, A_4_4_i;
assign   A_1_1_i = (~A_1_1) + 28'd1, A_1_2_i = (~A_1_2) + 28'd1, A_1_3_i = (~A_1_3) + 28'd1, A_1_4_i = (~A_1_4) + 28'd1;
assign   A_2_1_i = (~A_2_1) + 28'd1, A_2_2_i = (~A_2_2) + 28'd1, A_2_3_i = (~A_2_3) + 28'd1, A_2_4_i = (~A_2_4) + 28'd1;
assign   A_3_1_i = (~A_3_1) + 28'd1, A_3_2_i = (~A_3_2) + 28'd1, A_3_3_i = (~A_3_3) + 28'd1, A_3_4_i = (~A_3_4) + 28'd1;
assign   A_4_1_i = (~A_4_1) + 28'd1, A_4_2_i = (~A_4_2) + 28'd1, A_4_3_i = (~A_4_3) + 28'd1, A_4_4_i = (~A_4_4) + 28'd1;

//先定义矩阵中16个数的booth因子,采用Radix-4，28位数据有14个Booth因子
wire [2:0] A_1_1_Booth [0:13];
wire [2:0] A_1_2_Booth [0:13];
wire [2:0] A_1_3_Booth [0:13];
wire [2:0] A_1_4_Booth [0:13];

wire [2:0] A_2_1_Booth [0:13];
wire [2:0] A_2_2_Booth [0:13];
wire [2:0] A_2_3_Booth [0:13];
wire [2:0] A_2_4_Booth [0:13];

wire [2:0] A_3_1_Booth [0:13];
wire [2:0] A_3_2_Booth [0:13];
wire [2:0] A_3_3_Booth [0:13];
wire [2:0] A_3_4_Booth [0:13];

wire [2:0] A_4_1_Booth [0:13];
wire [2:0] A_4_2_Booth [0:13];
wire [2:0] A_4_3_Booth [0:13];
wire [2:0] A_4_4_Booth [0:13];








//为Booth因子赋值
//第一行
assign A_1_1_Booth[0]  =  {A_1_1[1:0],1'b0},  A_1_2_Booth[0]  =  {A_1_2[1:0],1'b0},  A_1_3_Booth[0]  =  {A_1_3[1:0],1'b0},  A_1_4_Booth[0]  =  {A_1_4[1:0],1'b0};
assign A_1_1_Booth[1]  =  A_1_1[3:1],         A_1_2_Booth[1]  =  A_1_2[3:1],         A_1_3_Booth[1]  =  A_1_3[3:1],         A_1_4_Booth[1]  =  A_1_4[3:1];         
assign A_1_1_Booth[2]  =  A_1_1[5:3],         A_1_2_Booth[2]  =  A_1_2[5:3],         A_1_3_Booth[2]  =  A_1_3[5:3],         A_1_4_Booth[2]  =  A_1_4[5:3];
assign A_1_1_Booth[3]  =  A_1_1[7:5],         A_1_2_Booth[3]  =  A_1_2[7:5],         A_1_3_Booth[3]  =  A_1_3[7:5],         A_1_4_Booth[3]  =  A_1_4[7:5];
assign A_1_1_Booth[4]  =  A_1_1[9:7],         A_1_2_Booth[4]  =  A_1_2[9:7],         A_1_3_Booth[4]  =  A_1_3[9:7],         A_1_4_Booth[4]  =  A_1_4[9:7];
assign A_1_1_Booth[5]  =  A_1_1[11:9],        A_1_2_Booth[5]  =  A_1_2[11:9],        A_1_3_Booth[5]  =  A_1_3[11:9],        A_1_4_Booth[5]  =  A_1_4[11:9];
assign A_1_1_Booth[6]  =  A_1_1[13:11],       A_1_2_Booth[6]  =  A_1_2[13:11],       A_1_3_Booth[6]  =  A_1_3[13:11],       A_1_4_Booth[6]  =  A_1_4[13:11];
assign A_1_1_Booth[7]  =  A_1_1[15:13],       A_1_2_Booth[7]  =  A_1_2[15:13],       A_1_3_Booth[7]  =  A_1_3[15:13],       A_1_4_Booth[7]  =  A_1_4[15:13]; 
assign A_1_1_Booth[8]  =  A_1_1[17:15],       A_1_2_Booth[8]  =  A_1_2[17:15],       A_1_3_Booth[8]  =  A_1_3[17:15],       A_1_4_Booth[8]  =  A_1_4[17:15];
assign A_1_1_Booth[9]  =  A_1_1[19:17],       A_1_2_Booth[9]  =  A_1_2[19:17],       A_1_3_Booth[9]  =  A_1_3[19:17],       A_1_4_Booth[9]  =  A_1_4[19:17];
assign A_1_1_Booth[10] =  A_1_1[21:19],       A_1_2_Booth[10] =  A_1_2[21:19],       A_1_3_Booth[10] =  A_1_3[21:19],       A_1_4_Booth[10] =  A_1_4[21:19];
assign A_1_1_Booth[11] =  A_1_1[23:21],       A_1_2_Booth[11] =  A_1_2[23:21],       A_1_3_Booth[11] =  A_1_3[23:21],       A_1_4_Booth[11] =  A_1_4[23:21];
assign A_1_1_Booth[12] =  A_1_1[25:23],       A_1_2_Booth[12] =  A_1_2[25:23],       A_1_3_Booth[12] =  A_1_3[25:23],       A_1_4_Booth[12] =  A_1_4[25:23];
assign A_1_1_Booth[13] =  A_1_1[27:25],       A_1_2_Booth[13] =  A_1_2[27:25],       A_1_3_Booth[13] =  A_1_3[27:25],       A_1_4_Booth[13] =  A_1_4[27:25];

//第二行
assign A_2_1_Booth[0]  =  {A_2_1[1:0],1'b0},  A_2_2_Booth[0]  =  {A_2_2[1:0],1'b0},  A_2_3_Booth[0]  =  {A_2_3[1:0],1'b0},  A_2_4_Booth[0]  =  {A_2_4[1:0],1'b0};
assign A_2_1_Booth[1]  =  A_2_1[3:1],         A_2_2_Booth[1]  =  A_2_2[3:1],         A_2_3_Booth[1]  =  A_2_3[3:1],         A_2_4_Booth[1]  =  A_2_4[3:1];         
assign A_2_1_Booth[2]  =  A_2_1[5:3],         A_2_2_Booth[2]  =  A_2_2[5:3],         A_2_3_Booth[2]  =  A_2_3[5:3],         A_2_4_Booth[2]  =  A_2_4[5:3];
assign A_2_1_Booth[3]  =  A_2_1[7:5],         A_2_2_Booth[3]  =  A_2_2[7:5],         A_2_3_Booth[3]  =  A_2_3[7:5],         A_2_4_Booth[3]  =  A_2_4[7:5];
assign A_2_1_Booth[4]  =  A_2_1[9:7],         A_2_2_Booth[4]  =  A_2_2[9:7],         A_2_3_Booth[4]  =  A_2_3[9:7],         A_2_4_Booth[4]  =  A_2_4[9:7];
assign A_2_1_Booth[5]  =  A_2_1[11:9],        A_2_2_Booth[5]  =  A_2_2[11:9],        A_2_3_Booth[5]  =  A_2_3[11:9],        A_2_4_Booth[5]  =  A_2_4[11:9];
assign A_2_1_Booth[6]  =  A_2_1[13:11],       A_2_2_Booth[6]  =  A_2_2[13:11],       A_2_3_Booth[6]  =  A_2_3[13:11],       A_2_4_Booth[6]  =  A_2_4[13:11];
assign A_2_1_Booth[7]  =  A_2_1[15:13],       A_2_2_Booth[7]  =  A_2_2[15:13],       A_2_3_Booth[7]  =  A_2_3[15:13],       A_2_4_Booth[7]  =  A_2_4[15:13]; 
assign A_2_1_Booth[8]  =  A_2_1[17:15],       A_2_2_Booth[8]  =  A_2_2[17:15],       A_2_3_Booth[8]  =  A_2_3[17:15],       A_2_4_Booth[8]  =  A_2_4[17:15];
assign A_2_1_Booth[9]  =  A_2_1[19:17],       A_2_2_Booth[9]  =  A_2_2[19:17],       A_2_3_Booth[9]  =  A_2_3[19:17],       A_2_4_Booth[9]  =  A_2_4[19:17];
assign A_2_1_Booth[10] =  A_2_1[21:19],       A_2_2_Booth[10] =  A_2_2[21:19],       A_2_3_Booth[10] =  A_2_3[21:19],       A_2_4_Booth[10] =  A_2_4[21:19];
assign A_2_1_Booth[11] =  A_2_1[23:21],       A_2_2_Booth[11] =  A_2_2[23:21],       A_2_3_Booth[11] =  A_2_3[23:21],       A_2_4_Booth[11] =  A_2_4[23:21];
assign A_2_1_Booth[12] =  A_2_1[25:23],       A_2_2_Booth[12] =  A_2_2[25:23],       A_2_3_Booth[12] =  A_2_3[25:23],       A_2_4_Booth[12] =  A_2_4[25:23];
assign A_2_1_Booth[13] =  A_2_1[27:25],       A_2_2_Booth[13] =  A_2_2[27:25],       A_2_3_Booth[13] =  A_2_3[27:25],       A_2_4_Booth[13] =  A_2_4[27:25];

//第三行
assign A_3_1_Booth[0]  =  {A_3_1[1:0],1'b0},  A_3_2_Booth[0]  =  {A_3_2[1:0],1'b0},  A_3_3_Booth[0]  =  {A_3_3[1:0],1'b0},  A_3_4_Booth[0]  =  {A_3_4[1:0],1'b0};
assign A_3_1_Booth[1]  =  A_3_1[3:1],         A_3_2_Booth[1]  =  A_3_2[3:1],         A_3_3_Booth[1]  =  A_3_3[3:1],         A_3_4_Booth[1]  =  A_3_4[3:1];         
assign A_3_1_Booth[2]  =  A_3_1[5:3],         A_3_2_Booth[2]  =  A_3_2[5:3],         A_3_3_Booth[2]  =  A_3_3[5:3],         A_3_4_Booth[2]  =  A_3_4[5:3];
assign A_3_1_Booth[3]  =  A_3_1[7:5],         A_3_2_Booth[3]  =  A_3_2[7:5],         A_3_3_Booth[3]  =  A_3_3[7:5],         A_3_4_Booth[3]  =  A_3_4[7:5];
assign A_3_1_Booth[4]  =  A_3_1[9:7],         A_3_2_Booth[4]  =  A_3_2[9:7],         A_3_3_Booth[4]  =  A_3_3[9:7],         A_3_4_Booth[4]  =  A_3_4[9:7];
assign A_3_1_Booth[5]  =  A_3_1[11:9],        A_3_2_Booth[5]  =  A_3_2[11:9],        A_3_3_Booth[5]  =  A_3_3[11:9],        A_3_4_Booth[5]  =  A_3_4[11:9];
assign A_3_1_Booth[6]  =  A_3_1[13:11],       A_3_2_Booth[6]  =  A_3_2[13:11],       A_3_3_Booth[6]  =  A_3_3[13:11],       A_3_4_Booth[6]  =  A_3_4[13:11];
assign A_3_1_Booth[7]  =  A_3_1[15:13],       A_3_2_Booth[7]  =  A_3_2[15:13],       A_3_3_Booth[7]  =  A_3_3[15:13],       A_3_4_Booth[7]  =  A_3_4[15:13]; 
assign A_3_1_Booth[8]  =  A_3_1[17:15],       A_3_2_Booth[8]  =  A_3_2[17:15],       A_3_3_Booth[8]  =  A_3_3[17:15],       A_3_4_Booth[8]  =  A_3_4[17:15];
assign A_3_1_Booth[9]  =  A_3_1[19:17],       A_3_2_Booth[9]  =  A_3_2[19:17],       A_3_3_Booth[9]  =  A_3_3[19:17],       A_3_4_Booth[9]  =  A_3_4[19:17];
assign A_3_1_Booth[10] =  A_3_1[21:19],       A_3_2_Booth[10] =  A_3_2[21:19],       A_3_3_Booth[10] =  A_3_3[21:19],       A_3_4_Booth[10] =  A_3_4[21:19];
assign A_3_1_Booth[11] =  A_3_1[23:21],       A_3_2_Booth[11] =  A_3_2[23:21],       A_3_3_Booth[11] =  A_3_3[23:21],       A_3_4_Booth[11] =  A_3_4[23:21];
assign A_3_1_Booth[12] =  A_3_1[25:23],       A_3_2_Booth[12] =  A_3_2[25:23],       A_3_3_Booth[12] =  A_3_3[25:23],       A_3_4_Booth[12] =  A_3_4[25:23];
assign A_3_1_Booth[13] =  A_3_1[27:25],       A_3_2_Booth[13] =  A_3_2[27:25],       A_3_3_Booth[13] =  A_3_3[27:25],       A_3_4_Booth[13] =  A_3_4[27:25];

//第四行
assign A_4_1_Booth[0]  =  {A_4_1[1:0],1'b0},  A_4_2_Booth[0]  =  {A_4_2[1:0],1'b0},  A_4_3_Booth[0]  =  {A_4_3[1:0],1'b0},  A_4_4_Booth[0]  =  {A_4_4[1:0],1'b0};
assign A_4_1_Booth[1]  =  A_4_1[3:1],         A_4_2_Booth[1]  =  A_4_2[3:1],         A_4_3_Booth[1]  =  A_4_3[3:1],         A_4_4_Booth[1]  =  A_4_4[3:1];         
assign A_4_1_Booth[2]  =  A_4_1[5:3],         A_4_2_Booth[2]  =  A_4_2[5:3],         A_4_3_Booth[2]  =  A_4_3[5:3],         A_4_4_Booth[2]  =  A_4_4[5:3];
assign A_4_1_Booth[3]  =  A_4_1[7:5],         A_4_2_Booth[3]  =  A_4_2[7:5],         A_4_3_Booth[3]  =  A_4_3[7:5],         A_4_4_Booth[3]  =  A_4_4[7:5];
assign A_4_1_Booth[4]  =  A_4_1[9:7],         A_4_2_Booth[4]  =  A_4_2[9:7],         A_4_3_Booth[4]  =  A_4_3[9:7],         A_4_4_Booth[4]  =  A_4_4[9:7];
assign A_4_1_Booth[5]  =  A_4_1[11:9],        A_4_2_Booth[5]  =  A_4_2[11:9],        A_4_3_Booth[5]  =  A_4_3[11:9],        A_4_4_Booth[5]  =  A_4_4[11:9];
assign A_4_1_Booth[6]  =  A_4_1[13:11],       A_4_2_Booth[6]  =  A_4_2[13:11],       A_4_3_Booth[6]  =  A_4_3[13:11],       A_4_4_Booth[6]  =  A_4_4[13:11];
assign A_4_1_Booth[7]  =  A_4_1[15:13],       A_4_2_Booth[7]  =  A_4_2[15:13],       A_4_3_Booth[7]  =  A_4_3[15:13],       A_4_4_Booth[7]  =  A_4_4[15:13]; 
assign A_4_1_Booth[8]  =  A_4_1[17:15],       A_4_2_Booth[8]  =  A_4_2[17:15],       A_4_3_Booth[8]  =  A_4_3[17:15],       A_4_4_Booth[8]  =  A_4_4[17:15];
assign A_4_1_Booth[9]  =  A_4_1[19:17],       A_4_2_Booth[9]  =  A_4_2[19:17],       A_4_3_Booth[9]  =  A_4_3[19:17],       A_4_4_Booth[9]  =  A_4_4[19:17];
assign A_4_1_Booth[10] =  A_4_1[21:19],       A_4_2_Booth[10] =  A_4_2[21:19],       A_4_3_Booth[10] =  A_4_3[21:19],       A_4_4_Booth[10] =  A_4_4[21:19];
assign A_4_1_Booth[11] =  A_4_1[23:21],       A_4_2_Booth[11] =  A_4_2[23:21],       A_4_3_Booth[11] =  A_4_3[23:21],       A_4_4_Booth[11] =  A_4_4[23:21];
assign A_4_1_Booth[12] =  A_4_1[25:23],       A_4_2_Booth[12] =  A_4_2[25:23],       A_4_3_Booth[12] =  A_4_3[25:23],       A_4_4_Booth[12] =  A_4_4[25:23];
assign A_4_1_Booth[13] =  A_4_1[27:25],       A_4_2_Booth[13] =  A_4_2[27:25],       A_4_3_Booth[13] =  A_4_3[27:25],       A_4_4_Booth[13] =  A_4_4[27:25];










//C_1_1
reg [57:0] C_1_1_Add1_mult[0:13];reg [57:0] C_1_1_Add2_mult[0:13];reg [57:0] C_1_1_Add3_mult[0:13];reg [57:0] C_1_1_Add4_mult[0:13];

//C_1_2
reg [57:0] C_1_2_Add1_mult[0:13];reg [57:0] C_1_2_Add2_mult[0:13];reg [57:0] C_1_2_Add3_mult[0:13];reg [57:0] C_1_2_Add4_mult[0:13];

//C_1_3
reg [57:0] C_1_3_Add1_mult[0:13];reg [57:0] C_1_3_Add2_mult[0:13];reg [57:0] C_1_3_Add3_mult[0:13];reg [57:0] C_1_3_Add4_mult[0:13];

//C_1_4
reg [57:0] C_1_4_Add1_mult[0:13];reg [57:0] C_1_4_Add2_mult[0:13];reg [57:0] C_1_4_Add3_mult[0:13];reg [57:0] C_1_4_Add4_mult[0:13];

//C_2_1
reg [57:0] C_2_1_Add1_mult[0:13];reg [57:0] C_2_1_Add2_mult[0:13];reg [57:0] C_2_1_Add3_mult[0:13];reg [57:0] C_2_1_Add4_mult[0:13];

//C_2_2
reg [57:0] C_2_2_Add1_mult[0:13];reg [57:0] C_2_2_Add2_mult[0:13];reg [57:0] C_2_2_Add3_mult[0:13];reg [57:0] C_2_2_Add4_mult[0:13];

//C_2_3
reg [57:0] C_2_3_Add1_mult[0:13];reg [57:0] C_2_3_Add2_mult[0:13];reg [57:0] C_2_3_Add3_mult[0:13];reg [57:0] C_2_3_Add4_mult[0:13];

//C_2_4
reg [57:0] C_2_4_Add1_mult[0:13];reg [57:0] C_2_4_Add2_mult[0:13];reg [57:0] C_2_4_Add3_mult[0:13];reg [57:0] C_2_4_Add4_mult[0:13];

//C_3_1
reg [57:0] C_3_1_Add1_mult[0:13];reg [57:0] C_3_1_Add2_mult[0:13];reg [57:0] C_3_1_Add3_mult[0:13];reg [57:0] C_3_1_Add4_mult[0:13];

//C_3_2
reg [57:0] C_3_2_Add1_mult[0:13];reg [57:0] C_3_2_Add2_mult[0:13];reg [57:0] C_3_2_Add3_mult[0:13];reg [57:0] C_3_2_Add4_mult[0:13];

//C_3_3
reg [57:0] C_3_3_Add1_mult[0:13];reg [57:0] C_3_3_Add2_mult[0:13];reg [57:0] C_3_3_Add3_mult[0:13];reg [57:0] C_3_3_Add4_mult[0:13];

//C_3_4
reg [57:0] C_3_4_Add1_mult[0:13];reg [57:0] C_3_4_Add2_mult[0:13];reg [57:0] C_3_4_Add3_mult[0:13];reg [57:0] C_3_4_Add4_mult[0:13];

//C_4_1
reg [57:0] C_4_1_Add1_mult[0:13];reg [57:0] C_4_1_Add2_mult[0:13];reg [57:0] C_4_1_Add3_mult[0:13];reg [57:0] C_4_1_Add4_mult[0:13];

//C_4_2
reg [57:0] C_4_2_Add1_mult[0:13];reg [57:0] C_4_2_Add2_mult[0:13];reg [57:0] C_4_2_Add3_mult[0:13];reg [57:0] C_4_2_Add4_mult[0:13];

//C_4_3
reg [57:0] C_4_3_Add1_mult[0:13];reg [57:0] C_4_3_Add2_mult[0:13];reg [57:0] C_4_3_Add3_mult[0:13];reg [57:0] C_4_3_Add4_mult[0:13];

//C_4_4
reg [57:0] C_4_4_Add1_mult[0:13];reg [57:0] C_4_4_Add2_mult[0:13];reg [57:0] C_4_4_Add3_mult[0:13];reg [57:0] C_4_4_Add4_mult[0:13];




//////////////////////////////////提前计算C_1_1:///////////////////////////////////////////////////////////////////////
/////////////提前计算C_1_1的相关信号///////////////////////////////////
reg C_1_1_Calcu_cnt_runing;
reg [2:0]C_1_1_Calcu_cnt;//计算C_1_1所用的节拍
//reg C_1_1_Calcu_finsh;//C_1_1计算完成标志
//C_1_1的四个乘积项
reg [57:0] C_1_1_Add1,C_1_1_Add2,C_1_1_Add3,C_1_1_Add4;

//计算C_1_1的节拍的时序
always@(posedge clk)
begin
    if (rst) 
    begin
        C_1_1_Calcu_cnt_runing <= 1'b0;
        C_1_1_Calcu_cnt <= 3'd0;       
    end
    else
    begin
      if(C_1_1_Calcu_Start)
        C_1_1_Calcu_cnt_runing <= 1'b1;
      if (C_1_1_Calcu_cnt == 5'd3) begin
        C_1_1_Calcu_cnt_runing <= 1'b0;
      end
      if (C_1_1_Calcu_cnt_runing) begin
        if (C_1_1_Calcu_cnt == 5'd3)
          C_1_1_Calcu_cnt <= 5'd0;
        else
          C_1_1_Calcu_cnt <= C_1_1_Calcu_cnt + 1'd1;
      end
      else
        begin
          C_1_1_Calcu_cnt <= 5'd0;
        end
    end
end
//////////////////////////////////////////////////////////////////////////

integer k ;
always@(*)
begin
        for (k = 0;k <= 13;k = k+1)
            begin
                C_1_1_Add1_mult[k] = 0;C_1_1_Add2_mult[k] = 0;C_1_1_Add3_mult[k] = 0;C_1_1_Add4_mult[k] = 0;
            end
     if(C_1_1_Calcu_Start)
        begin
//***************************计算C_1_1的第一项乘积（A_1_1 X A_1_1）*****************************************//
            for (k = 0;k <= 13;k = k+1 ) begin
              case(A_1_1_Booth[k])
                 3'b000,3'b111:      C_1_1_Add1_mult[k] = 58'd0;
                 3'b001,3'b010:      C_1_1_Add1_mult[k] = ({{30{A_1_1[27]}},A_1_1} << (k<<1));
                 3'b011:             C_1_1_Add1_mult[k] = ({{30{A_1_1[27]}},A_1_1} << 1 << (k<<1));
                 3'b100:             C_1_1_Add1_mult[k] = ({{30{A_1_1_i[27]}},A_1_1_i} << 1 << (k<<1));
                 3'b101,3'b110:      C_1_1_Add1_mult[k] = ({{30{A_1_1_i[27]}},A_1_1_i} << (k<<1));
              endcase                  
            end
//***************************计算C_1_1的第二项乘积（A_1_2 X A_2_1）*****************************************//
            for (k = 0;k <= 13;k = k+1 ) begin
              case(A_2_1_Booth[k])
                 3'b000,3'b111:      C_1_1_Add2_mult[k] = 58'd0;
                 3'b001,3'b010:      C_1_1_Add2_mult[k] = ({{30{A_1_2[27]}},A_1_2} << (k<<1));
                 3'b011:             C_1_1_Add2_mult[k] = ({{30{A_1_2[27]}},A_1_2} << 1 << (k<<1));
                 3'b100:             C_1_1_Add2_mult[k] = ({{30{A_1_2_i[27]}},A_1_2_i} << 1 << (k<<1));
                 3'b101,3'b110:      C_1_1_Add2_mult[k] = ({{30{A_1_2_i[27]}},A_1_2_i} << (k<<1));
              endcase                  
            end
//***************************计算C_1_1的第三项乘积（A_1_3 X A_3_1）*****************************************//
           for (k = 0;k <= 13;k = k+1 ) begin
             case(A_3_1_Booth[k])
                 3'b000,3'b111:      C_1_1_Add3_mult[k] = 58'd0;
                 3'b001,3'b010:      C_1_1_Add3_mult[k] = ({{30{A_1_3[27]}},A_1_3} << (k<<1));
                 3'b011:             C_1_1_Add3_mult[k] = ({{30{A_1_3[27]}},A_1_3} << 1 << (k<<1));
                 3'b100:             C_1_1_Add3_mult[k] = ({{30{A_1_3_i[27]}},A_1_3_i} << 1 << (k<<1));
                 3'b101,3'b110:      C_1_1_Add3_mult[k] = ({{30{A_1_3_i[27]}},A_1_3_i} << (k<<1));
             endcase                  
           end
//***************************计算C_1_1的第四项乘积（A_1_4 X A_4_1）*****************************************//
           for (k = 0;k <= 13;k = k+1 ) begin
             case(A_4_1_Booth[k])
                3'b000,3'b111:      C_1_1_Add4_mult[k] = 58'd0;
                3'b001,3'b010:      C_1_1_Add4_mult[k] = ({{30{A_1_4[27]}},A_1_4} << (k<<1));
                3'b011:             C_1_1_Add4_mult[k] = ({{30{A_1_4[27]}},A_1_4} << 1 << (k<<1));
                3'b100:             C_1_1_Add4_mult[k] = ({{30{A_1_4_i[27]}},A_1_4_i} << 1 << (k<<1));
                3'b101,3'b110:      C_1_1_Add4_mult[k] = ({{30{A_1_4_i[27]}},A_1_4_i} << (k<<1));
             endcase                  
           end          
        end
end
//给C_1_1赋值：
always@(posedge clk)
begin
    if (rst)
        begin
            C_1_1 <= 58'd0;
        end
    else if(C_1_1_Calcu_Start)
        begin
            C_1_1 <= C_1_1_Add1 + C_1_1_Add2 + C_1_1_Add3 + C_1_1_Add4;                       
        end
end

reg C_1_1_Valid_d;//需要对C_1_1_Calcu_finsh标记一拍，否则外面的控制器永远锁存不到正确的结果
//计算完成后给控制器发送信号，开始写入C_1_1
always@(posedge clk)
begin
    if (rst)begin
        C_1_1_Calcu_finsh <= 1'd0;
        C_1_1_Valid_d <= 1'd0;
    end
    else 
        begin
            if ( C_1_1_Calcu_Start)
                C_1_1_Valid_d <= 1'd1;
            else
                C_1_1_Valid_d <= 1'd0;
        end
    C_1_1_Calcu_finsh <= C_1_1_Valid_d;
end
///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////


//////////////////////////////////提前计算C_1_2:///////////////////////////////////////////////////////////////////////
/////////////提前计算C_1_2的相关信号///////////////////////////////////
reg C_1_2_Calcu_cnt_runing;
reg [2:0]C_1_2_Calcu_cnt;//计算C_1_1所用的节拍
//reg C_1_1_Calcu_finsh;//C_1_1计算完成标志
//C_1_1的四个乘积项
reg [57:0] C_1_2_Add1,C_1_2_Add2,C_1_2_Add3,C_1_2_Add4;

//计算C_1_2的节拍的时序
always@(posedge clk)
begin
    if (rst) 
    begin
        C_1_2_Calcu_cnt_runing <= 1'b0;
        C_1_2_Calcu_cnt <= 3'd0;       
    end
    else
    begin
      if(C_1_2_Calcu_Start)
        C_1_2_Calcu_cnt_runing <= 1'b1;
      if (C_1_2_Calcu_cnt == 5'd3) begin
        C_1_2_Calcu_cnt_runing <= 1'b0;
      end
      if (C_1_2_Calcu_cnt_runing) begin
        if (C_1_2_Calcu_cnt == 5'd3)
          C_1_2_Calcu_cnt <= 5'd0;
        else
          C_1_2_Calcu_cnt <= C_1_2_Calcu_cnt + 1'd1;
      end
      else
        begin
          C_1_2_Calcu_cnt <= 5'd0;
        end
    end
end
//////////////////////////////////////////////////////////////////////////

integer m ;
always@(*)
begin
        for (m = 0;m <= 13;m = m+1)
            begin
                C_1_2_Add1_mult[m] = 0;C_1_2_Add2_mult[m] = 0;C_1_2_Add3_mult[m] = 0;C_1_2_Add4_mult[m] = 0;
            end
        if(C_1_2_Calcu_Start )
        begin
//***************************计算C_1_2的第一项乘积（A_1_1 X A_1_2）*****************************************//
            for (m = 0;m <= 13;m = m+1 ) begin
              case(A_1_2_Booth[m])
                 3'b000,3'b111:      C_1_2_Add1_mult[m] = 58'd0;
                 3'b001,3'b010:      C_1_2_Add1_mult[m] = ({{30{A_1_1[27]}},A_1_1} << (m<<1));
                 3'b011:             C_1_2_Add1_mult[m] = ({{30{A_1_1[27]}},A_1_1} << 1 << (m<<1));
                 3'b100:             C_1_2_Add1_mult[m] = ({{30{A_1_1_i[27]}},A_1_1_i} << 1 << (m<<1));
                 3'b101,3'b110:      C_1_2_Add1_mult[m] = ({{30{A_1_1_i[27]}},A_1_1_i} << (m<<1));
              endcase                  
            end
//***************************计算C_1_2的第二项乘积（A_1_2 X A_2_2）*****************************************//
            for (m = 0;m <= 13;m = m+1 ) begin
              case(A_2_2_Booth[m])
                 3'b000,3'b111:      C_1_2_Add2_mult[m] = 58'd0;
                 3'b001,3'b010:      C_1_2_Add2_mult[m] = ({{30{A_1_2[27]}},A_1_2} << (m<<1));
                 3'b011:             C_1_2_Add2_mult[m] = ({{30{A_1_2[27]}},A_1_2} << 1 << (m<<1));
                 3'b100:             C_1_2_Add2_mult[m] = ({{30{A_1_2_i[27]}},A_1_2_i} << 1 << (m<<1));
                 3'b101,3'b110:      C_1_2_Add2_mult[m] = ({{30{A_1_2_i[27]}},A_1_2_i} << (m<<1));
              endcase                  
            end
//***************************计算C_1_2的第三项乘积（A_1_3 X A_3_2）*****************************************//
           for (m = 0;m <= 13;m = m+1 ) begin
             case(A_3_2_Booth[m])
                 3'b000,3'b111:      C_1_2_Add3_mult[m] = 58'd0;
                 3'b001,3'b010:      C_1_2_Add3_mult[m] = ({{30{A_1_3[27]}},A_1_3} << (m<<1));
                 3'b011:             C_1_2_Add3_mult[m] = ({{30{A_1_3[27]}},A_1_3} << 1 << (m<<1));
                 3'b100:             C_1_2_Add3_mult[m] = ({{30{A_1_3_i[27]}},A_1_3_i} << 1 << (m<<1));
                 3'b101,3'b110:      C_1_2_Add3_mult[m] = ({{30{A_1_3_i[27]}},A_1_3_i} << (m<<1));
             endcase                  
           end
//***************************计算C_1_2的第四项乘积（A_1_4 X A_4_2）*****************************************//
           for (m = 0;m <= 13;m = m+1 ) begin
             case(A_4_2_Booth[m])
                3'b000,3'b111:      C_1_2_Add4_mult[m] = 58'd0;
                3'b001,3'b010:      C_1_2_Add4_mult[m] = ({{30{A_1_4[27]}},A_1_4} << (m<<1));
                3'b011:             C_1_2_Add4_mult[m] = ({{30{A_1_4[27]}},A_1_4} << 1 << (m<<1));
                3'b100:             C_1_2_Add4_mult[m] = ({{30{A_1_4_i[27]}},A_1_4_i} << 1 << (m<<1));
                3'b101,3'b110:      C_1_2_Add4_mult[m] = ({{30{A_1_4_i[27]}},A_1_4_i} << (m<<1));
             endcase                  
           end          
        end
end

reg C_1_2_Valid_d;
//给C_1_2赋值：
always@(posedge clk)
begin
    if (rst)
        begin
            C_1_2 <= 58'd0;
        end
    else if(C_1_2_Calcu_Start)
        begin
            C_1_2 <= C_1_2_Add1 + C_1_2_Add2 + C_1_2_Add3 + C_1_2_Add4;                       
        end
end
//计算完成后给控制器发送信号，开始写入C_1_2
always@(posedge clk)
begin
    if (rst)begin
        C_1_2_Calcu_finsh <= 1'd0;
        C_1_2_Valid_d <= 1'd0;
    end
    else 
        begin//保证计算完成信号拉高至少20ns
            if (C_1_2_Calcu_Start)
                C_1_2_Valid_d <= 1'd1;
            else
                C_1_2_Valid_d <= 1'd0;
        end
        C_1_2_Calcu_finsh <= C_1_2_Valid_d;
end
///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////


//////////////////////////////////提前计算C_1_3:///////////////////////////////////////////////////////////////////////
/////////////提前计算C_1_3的相关信号///////////////////////////////////
reg C_1_3_Calcu_cnt_runing;
reg [2:0]C_1_3_Calcu_cnt;//计算C_1_1所用的节拍
//reg C_1_1_Calcu_finsh;//C_1_1计算完成标志
//C_1_1的四个乘积项
reg [57:0] C_1_3_Add1,C_1_3_Add2,C_1_3_Add3,C_1_3_Add4;

//计算C_1_3的节拍的时序
always@(posedge clk)
begin
    if (rst) 
    begin
        C_1_3_Calcu_cnt_runing <= 1'b0;
        C_1_3_Calcu_cnt <= 3'd0;       
    end
    else
    begin
      if(C_1_3_Calcu_Start)
        C_1_3_Calcu_cnt_runing <= 1'b1;
      if (C_1_3_Calcu_cnt == 5'd3) begin
        C_1_3_Calcu_cnt_runing <= 1'b0;
      end
      if (C_1_3_Calcu_cnt_runing) begin
        if (C_1_3_Calcu_cnt == 5'd3)
          C_1_3_Calcu_cnt <= 5'd0;
        else
          C_1_3_Calcu_cnt <= C_1_3_Calcu_cnt + 1'd1;
      end
      else
        begin
          C_1_3_Calcu_cnt <= 5'd0;
        end
    end
end
//////////////////////////////////////////////////////////////////////////

integer p ;
always@(*)
begin
        for (p = 0;p <= 13;p = p+1)
            begin
                C_1_3_Add1_mult[p] = 0;C_1_3_Add2_mult[p] = 0;C_1_3_Add3_mult[p] = 0;C_1_3_Add4_mult[p] = 0;
            end
        if(C_1_3_Calcu_Start)
        begin
//***************************计算C_1_3的第一项乘积（A_1_1 X A_1_3）*****************************************//
            for (p = 0;p <= 13;p = p+1 ) begin
              case(A_1_3_Booth[p])
                 3'b000,3'b111:      C_1_3_Add1_mult[p] = 58'd0;
                 3'b001,3'b010:      C_1_3_Add1_mult[p] = ({{30{A_1_1[27]}},A_1_1} << (p<<1));
                 3'b011:             C_1_3_Add1_mult[p] = ({{30{A_1_1[27]}},A_1_1} << 1 << (p<<1));
                 3'b100:             C_1_3_Add1_mult[p] = ({{30{A_1_1_i[27]}},A_1_1_i} << 1 << (p<<1));
                 3'b101,3'b110:      C_1_3_Add1_mult[p] = ({{30{A_1_1_i[27]}},A_1_1_i} << (p<<1));
              endcase                  
            end
//***************************计算C_1_3的第二项乘积（A_1_2 X A_2_3）*****************************************//
            for (p = 0;p <= 13;p = p+1 ) begin
              case(A_2_3_Booth[p])
                 3'b000,3'b111:      C_1_3_Add2_mult[p] = 58'd0;
                 3'b001,3'b010:      C_1_3_Add2_mult[p] = ({{30{A_1_2[27]}},A_1_2} << (p<<1));
                 3'b011:             C_1_3_Add2_mult[p] = ({{30{A_1_2[27]}},A_1_2} << 1 << (p<<1));
                 3'b100:             C_1_3_Add2_mult[p] = ({{30{A_1_2_i[27]}},A_1_2_i} << 1 << (p<<1));
                 3'b101,3'b110:      C_1_3_Add2_mult[p] = ({{30{A_1_2_i[27]}},A_1_2_i} << (p<<1));
              endcase                  
            end
//***************************计算C_1_3的第三项乘积（A_1_3 X A_3_3）*****************************************//
           for (p = 0;p <= 13;p = p+1 ) begin
             case(A_3_3_Booth[p])
                 3'b000,3'b111:      C_1_3_Add3_mult[p] = 58'd0;
                 3'b001,3'b010:      C_1_3_Add3_mult[p] = ({{30{A_1_3[27]}},A_1_3} << (p<<1));
                 3'b011:             C_1_3_Add3_mult[p] = ({{30{A_1_3[27]}},A_1_3} << 1 << (p<<1));
                 3'b100:             C_1_3_Add3_mult[p] = ({{30{A_1_3_i[27]}},A_1_3_i} << 1 << (p<<1));
                 3'b101,3'b110:      C_1_3_Add3_mult[p] = ({{30{A_1_3_i[27]}},A_1_3_i} << (p<<1));
             endcase                  
           end
//***************************计算C_1_3的第四项乘积（A_1_4 X A_4_3）*****************************************//
           for (p = 0;p <= 13;p = p+1 ) begin
             case(A_4_3_Booth[p])
                3'b000,3'b111:      C_1_3_Add4_mult[p] = 58'd0;
                3'b001,3'b010:      C_1_3_Add4_mult[p] = ({{30{A_1_4[27]}},A_1_4} << (p<<1));
                3'b011:             C_1_3_Add4_mult[p] = ({{30{A_1_4[27]}},A_1_4} << 1 << (p<<1));
                3'b100:             C_1_3_Add4_mult[p] = ({{30{A_1_4_i[27]}},A_1_4_i} << 1 << (p<<1));
                3'b101,3'b110:      C_1_3_Add4_mult[p] = ({{30{A_1_4_i[27]}},A_1_4_i} << (p<<1));
             endcase                  
           end          
        end
end
//给C_1_3赋值：
always@(posedge clk)
begin
    if (rst)
        begin
            C_1_3 <= 58'd0;
        end
    else if(C_1_3_Calcu_Start)
        begin
            C_1_3 <= C_1_3_Add1 + C_1_3_Add2 + C_1_3_Add3 + C_1_3_Add4;                       
        end
end
//计算完成后给控制器发送信号，开始写入C_1_3
reg C_1_3_Valid_d;
always@(posedge clk)
begin
    if (rst)begin
        C_1_3_Calcu_finsh <= 1'd0;
        C_1_3_Valid_d <= 1'd0;
    end
    else 
        begin
            if (C_1_3_Calcu_Start)
                C_1_3_Valid_d <= 1'd1;
            else
                C_1_3_Valid_d <= 1'd0;
        end
      C_1_3_Calcu_finsh <= C_1_3_Valid_d;
end
///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////

/////////////////////////////////////////////////////计算剩余元素////////////////////////////////////////////////////////////
//定义计算节拍
reg [4:0]pipeline_cnt;
reg cnt_running;

always@(posedge clk)
begin
    if (rst) 
    begin
        pipeline_cnt <= 5'd0;
        cnt_running <= 1'b0;      
    end
    else
    begin
      if(C_Others_Calcu_Start)
        cnt_running <= 1'b1;
      if (pipeline_cnt == 5'd3) begin
        cnt_running <= 1'b0;
      end
      if (cnt_running) begin
        if (pipeline_cnt == 5'd3)
          pipeline_cnt <= 5'd0;
        else
          pipeline_cnt <= pipeline_cnt + 1'd1;
      end
      else
        begin
          pipeline_cnt <= 5'd0;
        end
    end
end


integer i ;
always@(*)
begin
        for (i = 0;i <= 13;i = i+1)
            begin
                //C_1_1_Add1_mult[i] <= 0;C_1_1_Add2_mult[i] <= 0;C_1_1_Add3_mult[i] <= 0;C_1_1_Add4_mult[i] <= 0;
                //C_1_2_Add1_mult[i] <= 0;C_1_2_Add2_mult[i] <= 0;C_1_2_Add3_mult[i] <= 0;C_1_2_Add4_mult[i] <= 0;
                //C_1_3_Add1_mult[i] <= 0;C_1_3_Add2_mult[i] <= 0;C_1_3_Add3_mult[i] <= 0;C_1_3_Add4_mult[i] <= 0;
                C_1_4_Add1_mult[i] = 0;C_1_4_Add2_mult[i] = 0;C_1_4_Add3_mult[i] = 0;C_1_4_Add4_mult[i] = 0;

                C_2_1_Add1_mult[i] = 0;C_2_1_Add2_mult[i] = 0;C_2_1_Add3_mult[i] = 0;C_2_1_Add4_mult[i] = 0;
                C_2_2_Add1_mult[i] = 0;C_2_2_Add2_mult[i] = 0;C_2_2_Add3_mult[i] = 0;C_2_2_Add4_mult[i] = 0;
                C_2_3_Add1_mult[i] = 0;C_2_3_Add2_mult[i] = 0;C_2_3_Add3_mult[i] = 0;C_2_3_Add4_mult[i] = 0;
                C_2_4_Add1_mult[i] = 0;C_2_4_Add2_mult[i] = 0;C_2_4_Add3_mult[i] = 0;C_2_4_Add4_mult[i] = 0;                

                C_3_1_Add1_mult[i] = 0;C_3_1_Add2_mult[i] = 0;C_3_1_Add3_mult[i] = 0;C_3_1_Add4_mult[i] = 0;
                C_3_2_Add1_mult[i] = 0;C_3_2_Add2_mult[i] = 0;C_3_2_Add3_mult[i] = 0;C_3_2_Add4_mult[i] = 0;
                C_3_3_Add1_mult[i] = 0;C_3_3_Add2_mult[i] = 0;C_3_3_Add3_mult[i] = 0;C_3_3_Add4_mult[i] = 0;
                C_3_4_Add1_mult[i] = 0;C_3_4_Add2_mult[i] = 0;C_3_4_Add3_mult[i] = 0;C_3_4_Add4_mult[i] = 0;                

                C_4_1_Add1_mult[i] = 0;C_4_1_Add2_mult[i] = 0;C_4_1_Add3_mult[i] = 0;C_4_1_Add4_mult[i] = 0;
                C_4_2_Add1_mult[i] = 0;C_4_2_Add2_mult[i] = 0;C_4_2_Add3_mult[i] = 0;C_4_2_Add4_mult[i] = 0;
                C_4_3_Add1_mult[i] = 0;C_4_3_Add2_mult[i] = 0;C_4_3_Add3_mult[i] = 0;C_4_3_Add4_mult[i] = 0;
                C_4_4_Add1_mult[i] = 0;C_4_4_Add2_mult[i] = 0;C_4_4_Add3_mult[i] = 0;C_4_4_Add4_mult[i] = 0;
            end
          if(C_Others_Calcu_Start)
            begin
////////////////////////////////////////////////////////////////////////////////////////////////////////////


//***************************计算C_1_4的第一项乘积（A_1_1 X A_1_4）*****************************************//
           for (i = 0;i <= 13;i = i+1 ) begin
             case(A_1_4_Booth[i])
                3'b000,3'b111:      C_1_4_Add1_mult[i] = 58'd0;
                3'b001,3'b010:      C_1_4_Add1_mult[i] = ({{30{A_1_1[27]}},A_1_1} << (i<<1));
                3'b011:             C_1_4_Add1_mult[i] = ({{30{A_1_1[27]}},A_1_1} << 1 << (i<<1));
                3'b100:             C_1_4_Add1_mult[i] = ({{30{A_1_1_i[27]}},A_1_1_i} << 1 << (i<<1));
                3'b101,3'b110:      C_1_4_Add1_mult[i] = ({{30{A_1_1_i[27]}},A_1_1_i} << (i<<1));
             endcase                  
           end
//***************************计算C_1_4的第二项乘积（A_1_2 X A_2_4）*****************************************//
           for (i = 0;i <= 13;i = i+1 ) begin
             case(A_2_4_Booth[i])
                 3'b000,3'b111:      C_1_4_Add2_mult[i] = 58'd0;
                 3'b001,3'b010:      C_1_4_Add2_mult[i] = ({{30{A_1_2[27]}},A_1_2} << (i<<1));
                 3'b011:             C_1_4_Add2_mult[i] = ({{30{A_1_2[27]}},A_1_2} << 1 << (i<<1));
                 3'b100:             C_1_4_Add2_mult[i] = ({{30{A_1_2_i[27]}},A_1_2_i} << 1 << (i<<1));
                 3'b101,3'b110:      C_1_4_Add2_mult[i] = ({{30{A_1_2_i[27]}},A_1_2_i} << (i<<1));         
             endcase                  
           end
//***************************计算C_1_4的第三项乘积（A_1_3 X A_3_4）*****************************************//
           for (i = 0;i <= 13;i = i+1 ) begin
             case(A_3_4_Booth[i])
                3'b000,3'b111:      C_1_4_Add3_mult[i] = 58'd0;
                3'b001,3'b010:      C_1_4_Add3_mult[i] = ({{30{A_1_3[27]}},A_1_3} << (i<<1));
                3'b011:             C_1_4_Add3_mult[i] = ({{30{A_1_3[27]}},A_1_3} << 1 << (i<<1));
                3'b100:             C_1_4_Add3_mult[i] = ({{30{A_1_3_i[27]}},A_1_3_i} << 1 << (i<<1));
                3'b101,3'b110:      C_1_4_Add3_mult[i] = ({{30{A_1_3_i[27]}},A_1_3_i} << (i<<1));      
             endcase                  
           end
//***************************计算C_1_4的第四项乘积（A_1_4 X A_4_4）*****************************************//
           for (i = 0;i <= 13;i = i+1 ) begin
             case(A_4_4_Booth[i])
                3'b000,3'b111:      C_1_4_Add4_mult[i] = 58'd0;
                3'b001,3'b010:      C_1_4_Add4_mult[i] = ({{30{A_1_4[27]}},A_1_4} << (i<<1));
                3'b011:             C_1_4_Add4_mult[i] = ({{30{A_1_4[27]}},A_1_4} << 1 << (i<<1));
                3'b100:             C_1_4_Add4_mult[i] = ({{30{A_1_4_i[27]}},A_1_4_i} << 1 << (i<<1));
                3'b101,3'b110:      C_1_4_Add4_mult[i] = ({{30{A_1_4_i[27]}},A_1_4_i} << (i<<1));
             endcase                  
           end

////////////////////////////////////////////////////////////////////////////////////////////////////////////

//***************************计算C_2_1的第一项乘积（A_2_1 X A_1_1）*****************************************//
           for (i = 0;i <= 13;i = i+1 ) begin
             case(A_1_1_Booth[i])
                3'b000,3'b111:      C_2_1_Add1_mult[i] = 58'd0;
                3'b001,3'b010:      C_2_1_Add1_mult[i] = ({{30{A_2_1[27]}},A_2_1} << (i<<1));
                3'b011:             C_2_1_Add1_mult[i] = ({{30{A_2_1[27]}},A_2_1} << 1 << (i<<1));
                3'b100:             C_2_1_Add1_mult[i] = ({{30{A_2_1_i[27]}},A_2_1_i} << 1 << (i<<1));
                3'b101,3'b110:      C_2_1_Add1_mult[i] = ({{30{A_2_1_i[27]}},A_2_1_i} << (i<<1));
             endcase                  
           end
//***************************计算C_2_1的第二项乘积（A_2_2 X A_2_1）*****************************************//
           for (i = 0;i <= 13;i = i+1 ) begin
             case(A_2_1_Booth[i])
                3'b000,3'b111:      C_2_1_Add2_mult[i] = 58'd0;
                3'b001,3'b010:      C_2_1_Add2_mult[i] = ({{30{A_2_2[27]}},A_2_2} << (i<<1));
                3'b011:             C_2_1_Add2_mult[i] = ({{30{A_2_2[27]}},A_2_2} << 1 << (i<<1));
                3'b100:             C_2_1_Add2_mult[i] = ({{30{A_2_2_i[27]}},A_2_2_i} << 1 << (i<<1));
                3'b101,3'b110:      C_2_1_Add2_mult[i] = ({{30{A_2_2_i[27]}},A_2_2_i} << (i<<1));
             endcase                  
           end
//***************************计算C_2_1的第三项乘积（A_2_3 X A_3_1）*****************************************//
           for (i = 0;i <= 13;i = i+1 ) begin
             case(A_3_1_Booth[i])
                3'b000,3'b111:      C_2_1_Add3_mult[i] = 58'd0;
                3'b001,3'b010:      C_2_1_Add3_mult[i] = ({{30{A_2_3[27]}},A_2_3} << (i<<1));
                3'b011:             C_2_1_Add3_mult[i] = ({{30{A_2_3[27]}},A_2_3} << 1 << (i<<1));
                3'b100:             C_2_1_Add3_mult[i] = ({{30{A_2_3_i[27]}},A_2_3_i} << 1 << (i<<1));
                3'b101,3'b110:      C_2_1_Add3_mult[i] = ({{30{A_2_3_i[27]}},A_2_3_i} << (i<<1));
             endcase                  
           end
//***************************计算C_2_1的第四项乘积（A_2_4 X A_4_1）*****************************************//
           for (i = 0;i <= 13;i = i+1 ) begin
             case(A_4_1_Booth[i])
                3'b000,3'b111:      C_2_1_Add4_mult[i] = 58'd0;
                3'b001,3'b010:      C_2_1_Add4_mult[i] = ({{30{A_2_4[27]}},A_2_4} << (i<<1));
                3'b011:             C_2_1_Add4_mult[i] = ({{30{A_2_4[27]}},A_2_4} << 1 << (i<<1));
                3'b100:             C_2_1_Add4_mult[i] = ({{30{A_2_4_i[27]}},A_2_4_i} << 1 << (i<<1));
                3'b101,3'b110:      C_2_1_Add4_mult[i] = ({{30{A_2_4_i[27]}},A_2_4_i} << (i<<1));
             endcase                  
           end


/////////////////////////////////////////////////////////////////////////////////////////////////////////

//***************************计算C_2_2的第一项乘积（A_2_1 X A_1_2）**************************************
           for (i = 0;i <= 13;i = i+1 ) begin
             case(A_1_2_Booth[i])
                3'b000,3'b111:      C_2_2_Add1_mult[i] = 58'd0;
                3'b001,3'b010:      C_2_2_Add1_mult[i] = ({{30{A_2_1[27]}},A_2_1} << (i<<1));
                3'b011:             C_2_2_Add1_mult[i] = ({{30{A_2_1[27]}},A_2_1} << 1 << (i<<1));
                3'b100:             C_2_2_Add1_mult[i] = ({{30{A_2_1_i[27]}},A_2_1_i} << 1 << (i<<1));
                3'b101,3'b110:      C_2_2_Add1_mult[i] = ({{30{A_2_1_i[27]}},A_2_1_i} << (i<<1));
             endcase                  
           end
//***************************计算C_2_2的第二项乘积（A_2_2 X A_2_2）**************************************
           for (i = 0;i <= 13;i = i+1 ) begin
             case(A_2_2_Booth[i])
                3'b000,3'b111:      C_2_2_Add2_mult[i] = 58'd0;
                3'b001,3'b010:      C_2_2_Add2_mult[i] = ({{30{A_2_2[27]}},A_2_2} << (i<<1));
                3'b011:             C_2_2_Add2_mult[i] = ({{30{A_2_2[27]}},A_2_2} << 1 << (i<<1));
                3'b100:             C_2_2_Add2_mult[i] = ({{30{A_2_2_i[27]}},A_2_2_i} << 1 << (i<<1));
                3'b101,3'b110:      C_2_2_Add2_mult[i] = ({{30{A_2_2_i[27]}},A_2_2_i} << (i<<1));
             endcase                  
           end
//***************************计算C_2_2的第三项乘积（A_2_3 X A_3_2）**************************************
           for (i = 0;i <= 13;i = i+1 ) begin
             case(A_3_2_Booth[i])
                 3'b000,3'b111:      C_2_2_Add3_mult[i] = 58'd0;
                 3'b001,3'b010:      C_2_2_Add3_mult[i] = ({{30{A_2_3[27]}},A_2_3} << (i<<1));
                 3'b011:             C_2_2_Add3_mult[i] = ({{30{A_2_3[27]}},A_2_3} << 1 << (i<<1));
                 3'b100:             C_2_2_Add3_mult[i] = ({{30{A_2_3_i[27]}},A_2_3_i} << 1 << (i<<1));
                 3'b101,3'b110:      C_2_2_Add3_mult[i] = ({{30{A_2_3_i[27]}},A_2_3_i} << (i<<1));
             endcase                  
           end
//***************************计算C_2_2的第四项乘积（A_2_4 X A_4_2）**************************************
           for (i = 0;i <= 13;i = i+1 ) begin
             case(A_4_2_Booth[i])
                3'b000,3'b111:      C_2_2_Add4_mult[i] = 58'd0;
                3'b001,3'b010:      C_2_2_Add4_mult[i] = ({{30{A_2_4[27]}},A_2_4} << (i<<1));
                3'b011:             C_2_2_Add4_mult[i] = ({{30{A_2_4[27]}},A_2_4} << 1 << (i<<1));
                3'b100:             C_2_2_Add4_mult[i] = ({{30{A_2_4_i[27]}},A_2_4_i} << 1 << (i<<1));
                3'b101,3'b110:      C_2_2_Add4_mult[i] = ({{30{A_2_4_i[27]}},A_2_4_i} << (i<<1));
             endcase                  
           end

/////////////////////////////////////////////////////////////////////////////////////////////////////////

//***************************计算C_2_3的第一项乘积（A_2_1 X A_1_3）**************************************
           for (i = 0;i <= 13;i = i+1 ) begin
             case(A_1_3_Booth[i])
                3'b000,3'b111:      C_2_3_Add1_mult[i] = 58'd0;
                3'b001,3'b010:      C_2_3_Add1_mult[i] = ({{30{A_2_1[27]}},A_2_1} << (i<<1));
                3'b011:             C_2_3_Add1_mult[i] = ({{30{A_2_1[27]}},A_2_1} << 1 << (i<<1));
                3'b100:             C_2_3_Add1_mult[i] = ({{30{A_2_1_i[27]}},A_2_1_i} << 1 << (i<<1));
                3'b101,3'b110:      C_2_3_Add1_mult[i] = ({{30{A_2_1_i[27]}},A_2_1_i} << (i<<1));
             endcase                  
           end
//***************************计算C_2_3的第二项乘积（A_2_2 X A_2_3）**************************************
           for (i = 0;i <= 13;i = i+1 ) begin
             case(A_2_3_Booth[i])
                3'b000,3'b111:      C_2_3_Add2_mult[i] = 58'd0;
                3'b001,3'b010:      C_2_3_Add2_mult[i] = ({{30{A_2_2[27]}},A_2_2} << (i<<1));
                3'b011:             C_2_3_Add2_mult[i] = ({{30{A_2_2[27]}},A_2_2} << 1 << (i<<1));
                3'b100:             C_2_3_Add2_mult[i] = ({{30{A_2_2_i[27]}},A_2_2_i} << 1 << (i<<1));
                3'b101,3'b110:      C_2_3_Add2_mult[i] = ({{30{A_2_2_i[27]}},A_2_2_i} << (i<<1));
             endcase                  
           end
//***************************计算C_2_3的第三项乘积（A_2_3 X A_3_3）**************************************
           for (i = 0;i <= 13;i = i+1 ) begin
             case(A_3_3_Booth[i])
                3'b000,3'b111:      C_2_3_Add3_mult[i] = 58'd0;
                3'b001,3'b010:      C_2_3_Add3_mult[i] = ({{30{A_2_3[27]}},A_2_3} << (i<<1));
                3'b011:             C_2_3_Add3_mult[i] = ({{30{A_2_3[27]}},A_2_3} << 1 << (i<<1));
                3'b100:             C_2_3_Add3_mult[i] = ({{30{A_2_3_i[27]}},A_2_3_i} << 1 << (i<<1));
                3'b101,3'b110:      C_2_3_Add3_mult[i] = ({{30{A_2_3_i[27]}},A_2_3_i} << (i<<1));
             endcase                  
           end
//***************************计算C_2_3的第四项乘积（A_2_4 X A_4_3）**************************************
           for (i = 0;i <= 13;i = i+1 ) begin
             case(A_4_3_Booth[i])
                3'b000,3'b111:      C_2_3_Add4_mult[i] = 58'd0;
                3'b001,3'b010:      C_2_3_Add4_mult[i] = ({{30{A_2_4[27]}},A_2_4} << (i<<1));
                3'b011:             C_2_3_Add4_mult[i] = ({{30{A_2_4[27]}},A_2_4} << 1 << (i<<1));
                3'b100:             C_2_3_Add4_mult[i] = ({{30{A_2_4_i[27]}},A_2_4_i} << 1 << (i<<1));
                3'b101,3'b110:      C_2_3_Add4_mult[i] = ({{30{A_2_4_i[27]}},A_2_4_i} << (i<<1));
             endcase                  
           end

/////////////////////////////////////////////////////////////////////////////////////////////////////////

//***************************计算C_2_4的第一项乘积（A_2_1 X A_1_4）**************************************
           for (i = 0;i <= 13;i = i+1 ) begin
             case(A_1_4_Booth[i])
                3'b000,3'b111:      C_2_4_Add1_mult[i] = 58'd0;
                3'b001,3'b010:      C_2_4_Add1_mult[i] = ({{30{A_2_1[27]}},A_2_1} << (i<<1));
                3'b011:             C_2_4_Add1_mult[i] = ({{30{A_2_1[27]}},A_2_1} << 1 << (i<<1));
                3'b100:             C_2_4_Add1_mult[i] = ({{30{A_2_1_i[27]}},A_2_1_i} << 1 << (i<<1));
                3'b101,3'b110:      C_2_4_Add1_mult[i] = ({{30{A_2_1_i[27]}},A_2_1_i} << (i<<1));
             endcase                  
           end
//***************************计算C_2_4的第二项乘积（A_2_2 X A_2_4）**************************************
           for (i = 0;i <= 13;i = i+1 ) begin
             case(A_2_4_Booth[i])
                 3'b000,3'b111:      C_2_4_Add2_mult[i] = 58'd0;
                 3'b001,3'b010:      C_2_4_Add2_mult[i] = ({{30{A_2_2[27]}},A_2_2} << (i<<1));
                 3'b011:             C_2_4_Add2_mult[i] = ({{30{A_2_2[27]}},A_2_2} << 1 << (i<<1));
                 3'b100:             C_2_4_Add2_mult[i] = ({{30{A_2_2_i[27]}},A_2_2_i} << 1 << (i<<1));
                 3'b101,3'b110:      C_2_4_Add2_mult[i] = ({{30{A_2_2_i[27]}},A_2_2_i} << (i<<1));
             endcase                  
           end
//***************************计算C_2_4的第三项乘积（A_2_3 X A_3_4）**************************************
           for (i = 0;i <= 13;i = i+1 ) begin
             case(A_3_4_Booth[i])
                 3'b000,3'b111:      C_2_4_Add3_mult[i] = 58'd0;
                 3'b001,3'b010:      C_2_4_Add3_mult[i] = ({{30{A_2_3[27]}},A_2_3} << (i<<1));
                 3'b011:             C_2_4_Add3_mult[i] = ({{30{A_2_3[27]}},A_2_3} << 1 << (i<<1));
                 3'b100:             C_2_4_Add3_mult[i] = ({{30{A_2_3_i[27]}},A_2_3_i} << 1 << (i<<1));
                 3'b101,3'b110:      C_2_4_Add3_mult[i] = ({{30{A_2_3_i[27]}},A_2_3_i} << (i<<1));
             endcase                  
           end
//***************************计算C_2_4的第四项乘积（A_2_4 X A_4_4）**************************************
           for (i = 0;i <= 13;i = i+1 ) begin
             case(A_4_4_Booth[i])
                3'b000,3'b111:      C_2_4_Add4_mult[i] = 58'd0;
                3'b001,3'b010:      C_2_4_Add4_mult[i] = ({{30{A_2_4[27]}},A_2_4} << (i<<1));
                3'b011:             C_2_4_Add4_mult[i] = ({{30{A_2_4[27]}},A_2_4} << 1 << (i<<1));
                3'b100:             C_2_4_Add4_mult[i] = ({{30{A_2_4_i[27]}},A_2_4_i} << 1 << (i<<1));
                3'b101,3'b110:      C_2_4_Add4_mult[i] = ({{30{A_2_4_i[27]}},A_2_4_i} << (i<<1));
             endcase                  
           end

////////////////////////////////////////////////////////////////////////////////////////////////////////////

//***************************计算C_3_1的第一项乘积（A_3_1 X A_1_1）*****************************************//
           for (i = 0;i <= 13;i = i+1 ) begin
             case(A_1_1_Booth[i])
                3'b000,3'b111:      C_3_1_Add1_mult[i] = 58'd0;
                3'b001,3'b010:      C_3_1_Add1_mult[i] = ({{30{A_3_1[27]}},A_3_1} << (i<<1));
                3'b011:             C_3_1_Add1_mult[i] = ({{30{A_3_1[27]}},A_3_1} << 1 << (i<<1));
                3'b100:             C_3_1_Add1_mult[i] = ({{30{A_3_1_i[27]}},A_3_1_i} << 1 << (i<<1));
                3'b101,3'b110:      C_3_1_Add1_mult[i] = ({{30{A_3_1_i[27]}},A_3_1_i} << (i<<1));
             endcase                  
           end
//***************************计算C_3_1的第二项乘积（A_3_2 X A_2_1）*****************************************//
           for (i = 0;i <= 13;i = i+1 ) begin
             case(A_2_1_Booth[i])
                3'b000,3'b111:      C_3_1_Add2_mult[i] = 58'd0;
                3'b001,3'b010:      C_3_1_Add2_mult[i] = ({{30{A_3_2[27]}},A_3_2} << (i<<1));
                3'b011:             C_3_1_Add2_mult[i] = ({{30{A_3_2[27]}},A_3_2} << 1 << (i<<1));
                3'b100:             C_3_1_Add2_mult[i] = ({{30{A_3_2_i[27]}},A_3_2_i} << 1 << (i<<1));
                3'b101,3'b110:      C_3_1_Add2_mult[i] = ({{30{A_3_2_i[27]}},A_3_2_i} << (i<<1));
             endcase                  
           end
//***************************计算C_3_1的第三项乘积（A_3_3 X A_3_1）*****************************************//
           for (i = 0;i <= 13;i = i+1 ) begin
             case(A_3_1_Booth[i])
                3'b000,3'b111:      C_3_1_Add3_mult[i] = 58'd0;
                3'b001,3'b010:      C_3_1_Add3_mult[i] = ({{30{A_3_3[27]}},A_3_3} << (i<<1));
                3'b011:             C_3_1_Add3_mult[i] = ({{30{A_3_3[27]}},A_3_3} << 1 << (i<<1));
                3'b100:             C_3_1_Add3_mult[i] = ({{30{A_3_3_i[27]}},A_3_3_i} << 1 << (i<<1));
                3'b101,3'b110:      C_3_1_Add3_mult[i] = ({{30{A_3_3_i[27]}},A_3_3_i} << (i<<1));
             endcase                  
           end
//***************************计算C_3_1的第四项乘积（A_3_4 X A_4_1）*****************************************//
           for (i = 0;i <= 13;i = i+1 ) begin
             case(A_4_1_Booth[i])
                3'b000,3'b111:      C_3_1_Add4_mult[i] = 58'd0;
                3'b001,3'b010:      C_3_1_Add4_mult[i] = ({{30{A_3_4[27]}},A_3_4} << (i<<1));
                3'b011:             C_3_1_Add4_mult[i] = ({{30{A_3_4[27]}},A_3_4} << 1 << (i<<1));
                3'b100:             C_3_1_Add4_mult[i] = ({{30{A_3_4_i[27]}},A_3_4_i} << 1 << (i<<1));
                3'b101,3'b110:      C_3_1_Add4_mult[i] = ({{30{A_3_4_i[27]}},A_3_4_i} << (i<<1));
             endcase                  
           end


/////////////////////////////////////////////////////////////////////////////////////////////////////////

//***************************计算C_3_2的第一项乘积（A_3_1 X A_1_2）**************************************
           for (i = 0;i <= 13;i = i+1 ) begin
             case(A_1_2_Booth[i])
                3'b000,3'b111:      C_3_2_Add1_mult[i] = 58'd0;
                3'b001,3'b010:      C_3_2_Add1_mult[i] = ({{30{A_3_1[27]}},A_3_1} << (i<<1));
                3'b011:             C_3_2_Add1_mult[i] = ({{30{A_3_1[27]}},A_3_1} << 1 << (i<<1));
                3'b100:             C_3_2_Add1_mult[i] = ({{30{A_3_1_i[27]}},A_3_1_i} << 1 << (i<<1));
                3'b101,3'b110:      C_3_2_Add1_mult[i] = ({{30{A_3_1_i[27]}},A_3_1_i} << (i<<1));
             endcase                  
           end
//***************************计算C_3_2的第二项乘积（A_3_2 X A_2_2）**************************************
           for (i = 0;i <= 13;i = i+1 ) begin
             case(A_2_2_Booth[i])
                3'b000,3'b111:      C_3_2_Add2_mult[i] = 58'd0;
                3'b001,3'b010:      C_3_2_Add2_mult[i] = ({{30{A_3_2[27]}},A_3_2} << (i<<1));
                3'b011:             C_3_2_Add2_mult[i] = ({{30{A_3_2[27]}},A_3_2} << 1 << (i<<1));
                3'b100:             C_3_2_Add2_mult[i] = ({{30{A_3_2_i[27]}},A_3_2_i} << 1 << (i<<1));
                3'b101,3'b110:      C_3_2_Add2_mult[i] = ({{30{A_3_2_i[27]}},A_3_2_i} << (i<<1));
             endcase                  
           end
//***************************计算C_3_2的第三项乘积（A_3_3 X A_3_2）**************************************
           for (i = 0;i <= 13;i = i+1 ) begin
             case(A_3_2_Booth[i])
                3'b000,3'b111:      C_3_2_Add3_mult[i] = 58'd0;
                3'b001,3'b010:      C_3_2_Add3_mult[i] = ({{30{A_3_3[27]}},A_3_3} << (i<<1));
                3'b011:             C_3_2_Add3_mult[i] = ({{30{A_3_3[27]}},A_3_3} << 1 << (i<<1));
                3'b100:             C_3_2_Add3_mult[i] = ({{30{A_3_3_i[27]}},A_3_3_i} << 1 << (i<<1));
                3'b101,3'b110:      C_3_2_Add3_mult[i] = ({{30{A_3_3_i[27]}},A_3_3_i} << (i<<1));
             endcase                  
           end
//***************************计算C_3_2的第四项乘积（A_3_4 X A_4_2）**************************************
           for (i = 0;i <= 13;i = i+1 ) begin
             case(A_4_2_Booth[i])
                3'b000,3'b111:      C_3_2_Add4_mult[i] = 58'd0;
                3'b001,3'b010:      C_3_2_Add4_mult[i] = ({{30{A_3_4[27]}},A_3_4} << (i<<1));
                3'b011:             C_3_2_Add4_mult[i] = ({{30{A_3_4[27]}},A_3_4} << 1 << (i<<1));
                3'b100:             C_3_2_Add4_mult[i] = ({{30{A_3_4_i[27]}},A_3_4_i} << 1 << (i<<1));
                3'b101,3'b110:      C_3_2_Add4_mult[i] = ({{30{A_3_4_i[27]}},A_3_4_i} << (i<<1));
             endcase                  
           end

/////////////////////////////////////////////////////////////////////////////////////////////////////////

//***************************计算C_3_3的第一项乘积（A_3_1 X A_1_3）**************************************
           for (i = 0;i <= 13;i = i+1 ) begin
             case(A_1_3_Booth[i])
                3'b000,3'b111:      C_3_3_Add1_mult[i] = 58'd0;
                3'b001,3'b010:      C_3_3_Add1_mult[i] = ({{30{A_3_1[27]}},A_3_1} << (i<<1));
                3'b011:             C_3_3_Add1_mult[i] = ({{30{A_3_1[27]}},A_3_1} << 1 << (i<<1));
                3'b100:             C_3_3_Add1_mult[i] = ({{30{A_3_1_i[27]}},A_3_1_i} << 1 << (i<<1));
                3'b101,3'b110:      C_3_3_Add1_mult[i] = ({{30{A_3_1_i[27]}},A_3_1_i} << (i<<1));
             endcase                  
           end
//***************************计算C_3_3的第二项乘积（A_3_2 X A_2_3）**************************************
           for (i = 0;i <= 13;i = i+1 ) begin
             case(A_2_3_Booth[i])
                3'b000,3'b111:      C_3_3_Add2_mult[i] = 58'd0;
                3'b001,3'b010:      C_3_3_Add2_mult[i] = ({{30{A_3_2[27]}},A_3_2} << (i<<1));
                3'b011:             C_3_3_Add2_mult[i] = ({{30{A_3_2[27]}},A_3_2} << 1 << (i<<1));
                3'b100:             C_3_3_Add2_mult[i] = ({{30{A_3_2_i[27]}},A_3_2_i} << 1 << (i<<1));
                3'b101,3'b110:      C_3_3_Add2_mult[i] = ({{30{A_3_2_i[27]}},A_3_2_i} << (i<<1));
             endcase                  
           end
//***************************计算C_3_3的第三项乘积（A_3_3 X A_3_3）**************************************
           for (i = 0;i <= 13;i = i+1 ) begin
             case(A_3_3_Booth[i])
                3'b000,3'b111:      C_3_3_Add3_mult[i] = 58'd0;
                3'b001,3'b010:      C_3_3_Add3_mult[i] = ({{30{A_3_3[27]}},A_3_3} << (i<<1));
                3'b011:             C_3_3_Add3_mult[i] = ({{30{A_3_3[27]}},A_3_3} << 1 << (i<<1));
                3'b100:             C_3_3_Add3_mult[i] = ({{30{A_3_3_i[27]}},A_3_3_i} << 1 << (i<<1));
                3'b101,3'b110:      C_3_3_Add3_mult[i] = ({{30{A_3_3_i[27]}},A_3_3_i} << (i<<1));
             endcase                  
           end
//***************************计算C_3_3的第四项乘积（A_3_4 X A_4_3）**************************************
           for (i = 0;i <= 13;i = i+1 ) begin
             case(A_4_3_Booth[i])
                3'b000,3'b111:      C_3_3_Add4_mult[i] = 58'd0;
                3'b001,3'b010:      C_3_3_Add4_mult[i] = ({{30{A_3_4[27]}},A_3_4} << (i<<1));
                3'b011:             C_3_3_Add4_mult[i] = ({{30{A_3_4[27]}},A_3_4} << 1 << (i<<1));
                3'b100:             C_3_3_Add4_mult[i] = ({{30{A_3_4_i[27]}},A_3_4_i} << 1 << (i<<1));
                3'b101,3'b110:      C_3_3_Add4_mult[i] = ({{30{A_3_4_i[27]}},A_3_4_i} << (i<<1));
             endcase                  
           end

/////////////////////////////////////////////////////////////////////////////////////////////////////////

//***************************计算C_3_4的第一项乘积（A_3_1 X A_1_4）**************************************
           for (i = 0;i <= 13;i = i+1 ) begin
             case(A_1_4_Booth[i])
                3'b000,3'b111:      C_3_4_Add1_mult[i] = 58'd0;
                3'b001,3'b010:      C_3_4_Add1_mult[i] = ({{30{A_3_1[27]}},A_3_1} << (i<<1));
                3'b011:             C_3_4_Add1_mult[i] = ({{30{A_3_1[27]}},A_3_1} << 1 << (i<<1));
                3'b100:             C_3_4_Add1_mult[i] = ({{30{A_3_1_i[27]}},A_3_1_i} << 1 << (i<<1));
                3'b101,3'b110:      C_3_4_Add1_mult[i] = ({{30{A_3_1_i[27]}},A_3_1_i} << (i<<1));
             endcase                  
           end
//***************************计算C_3_4的第二项乘积（A_3_2 X A_2_4）**************************************
           for (i = 0;i <= 13;i = i+1 ) begin
             case(A_2_4_Booth[i])
                3'b000,3'b111:      C_3_4_Add2_mult[i] = 58'd0;
                3'b001,3'b010:      C_3_4_Add2_mult[i] = ({{30{A_3_2[27]}},A_3_2} << (i<<1));
                3'b011:             C_3_4_Add2_mult[i] = ({{30{A_3_2[27]}},A_3_2} << 1 << (i<<1));
                3'b100:             C_3_4_Add2_mult[i] = ({{30{A_3_2_i[27]}},A_3_2_i} << 1 << (i<<1));
                3'b101,3'b110:      C_3_4_Add2_mult[i] = ({{30{A_3_2_i[27]}},A_3_2_i} << (i<<1));
             endcase                  
           end
//***************************计算C_3_4的第三项乘积（A_33 X A_3_4）**************************************
           for (i = 0;i <= 13;i = i+1 ) begin
             case(A_3_4_Booth[i])
                3'b000,3'b111:      C_3_4_Add3_mult[i] = 58'd0;
                3'b001,3'b010:      C_3_4_Add3_mult[i] = ({{30{A_3_3[27]}},A_3_3} << (i<<1));
                3'b011:             C_3_4_Add3_mult[i] = ({{30{A_3_3[27]}},A_3_3} << 1 << (i<<1));
                3'b100:             C_3_4_Add3_mult[i] = ({{30{A_3_3_i[27]}},A_3_3_i} << 1 << (i<<1));
                3'b101,3'b110:      C_3_4_Add3_mult[i] = ({{30{A_3_3_i[27]}},A_3_3_i} << (i<<1));
             endcase                  
           end
//***************************计算C_3_4的第四项乘积（A_34 X A_4_4）**************************************
           for (i = 0;i <= 13;i = i+1 ) begin
             case(A_4_4_Booth[i])
                3'b000,3'b111:      C_3_4_Add4_mult[i] = 58'd0;
                3'b001,3'b010:      C_3_4_Add4_mult[i] = ({{30{A_3_4[27]}},A_3_4} << (i<<1));
                3'b011:             C_3_4_Add4_mult[i] = ({{30{A_3_4[27]}},A_3_4} << 1 << (i<<1));
                3'b100:             C_3_4_Add4_mult[i] = ({{30{A_3_4_i[27]}},A_3_4_i} << 1 << (i<<1));
                3'b101,3'b110:      C_3_4_Add4_mult[i] = ({{30{A_3_4_i[27]}},A_3_4_i} << (i<<1));
             endcase                  
           end

////////////////////////////////////////////////////////////////////////////////////////////////////////////

//***************************计算C_4_1的第一项乘积（A_4_1 X A_1_1）*****************************************//
           for (i = 0;i <= 13;i = i+1 ) begin
             case(A_1_1_Booth[i])
                3'b000,3'b111:      C_4_1_Add1_mult[i] = 58'd0;
                3'b001,3'b010:      C_4_1_Add1_mult[i] = ({{30{A_4_1[27]}},A_4_1} << (i<<1));
                3'b011:             C_4_1_Add1_mult[i] = ({{30{A_4_1[27]}},A_4_1} << 1 << (i<<1));
                3'b100:             C_4_1_Add1_mult[i] = ({{30{A_4_1_i[27]}},A_4_1_i} << 1 << (i<<1));
                3'b101,3'b110:      C_4_1_Add1_mult[i] = ({{30{A_4_1_i[27]}},A_4_1_i} << (i<<1));
             endcase                  
           end
//***************************计算C_4_1的第二项乘积（A_42 X A_2_1）*****************************************//
           for (i = 0;i <= 13;i = i+1 ) begin
             case(A_2_1_Booth[i])
                3'b000,3'b111:      C_4_1_Add2_mult[i] = 58'd0;
                3'b001,3'b010:      C_4_1_Add2_mult[i] = ({{30{A_4_2[27]}},A_4_2} << (i<<1));
                3'b011:             C_4_1_Add2_mult[i] = ({{30{A_4_2[27]}},A_4_2} << 1 << (i<<1));
                3'b100:             C_4_1_Add2_mult[i] = ({{30{A_4_2_i[27]}},A_4_2_i} << 1 << (i<<1));
                3'b101,3'b110:      C_4_1_Add2_mult[i] = ({{30{A_4_2_i[27]}},A_4_2_i} << (i<<1));
             endcase                  
           end
//***************************计算C_4_1的第三项乘积（A_43 X A_3_1）*****************************************//
           for (i = 0;i <= 13;i = i+1 ) begin
             case(A_3_1_Booth[i])
                3'b000,3'b111:      C_4_1_Add3_mult[i] = 58'd0;
                3'b001,3'b010:      C_4_1_Add3_mult[i] = ({{30{A_4_3[27]}},A_4_3} << (i<<1));
                3'b011:             C_4_1_Add3_mult[i] = ({{30{A_4_3[27]}},A_4_3} << 1 << (i<<1));
                3'b100:             C_4_1_Add3_mult[i] = ({{30{A_4_3_i[27]}},A_4_3_i} << 1 << (i<<1));
                3'b101,3'b110:      C_4_1_Add3_mult[i] = ({{30{A_4_3_i[27]}},A_4_3_i} << (i<<1));
             endcase                  
           end
//***************************计算C_4_1的第四项乘积（A_44 X A_4_1）*****************************************//
           for (i = 0;i <= 13;i = i+1 ) begin
             case(A_4_1_Booth[i])
                3'b000,3'b111:      C_4_1_Add4_mult[i] = 58'd0;
                3'b001,3'b010:      C_4_1_Add4_mult[i] = ({{30{A_4_4[27]}},A_4_4} << (i<<1));
                3'b011:             C_4_1_Add4_mult[i] = ({{30{A_4_4[27]}},A_4_4} << 1 << (i<<1));
                3'b100:             C_4_1_Add4_mult[i] = ({{30{A_4_4_i[27]}},A_4_4_i} << 1 << (i<<1));
                3'b101,3'b110:      C_4_1_Add4_mult[i] = ({{30{A_4_4_i[27]}},A_4_4_i} << (i<<1));
             endcase                  
           end


/////////////////////////////////////////////////////////////////////////////////////////////////////////

//***************************计算C_4_2的第一项乘积（A_4_1 X A_1_2）**************************************
           for (i = 0;i <= 13;i = i+1 ) begin
             case(A_1_2_Booth[i])
                3'b000,3'b111:      C_4_2_Add1_mult[i] = 58'd0;
                3'b001,3'b010:      C_4_2_Add1_mult[i] = ({{30{A_4_1[27]}},A_4_1} << (i<<1));
                3'b011:             C_4_2_Add1_mult[i] = ({{30{A_4_1[27]}},A_4_1} << 1 << (i<<1));
                3'b100:             C_4_2_Add1_mult[i] = ({{30{A_4_1_i[27]}},A_4_1_i} << 1 << (i<<1));
                3'b101,3'b110:      C_4_2_Add1_mult[i] = ({{30{A_4_1_i[27]}},A_4_1_i} << (i<<1));
             endcase                  
           end
//***************************计算C_4_2的第二项乘积（A_42 X A_2_2）**************************************
           for (i = 0;i <= 13;i = i+1 ) begin
             case(A_2_2_Booth[i])
                3'b000,3'b111:      C_4_2_Add2_mult[i] = 58'd0;
                3'b001,3'b010:      C_4_2_Add2_mult[i] = ({{30{A_4_2[27]}},A_4_2} << (i<<1));
                3'b011:             C_4_2_Add2_mult[i] = ({{30{A_4_2[27]}},A_4_2} << 1 << (i<<1));
                3'b100:             C_4_2_Add2_mult[i] = ({{30{A_4_2_i[27]}},A_4_2_i} << 1 << (i<<1));
                3'b101,3'b110:      C_4_2_Add2_mult[i] = ({{30{A_4_2_i[27]}},A_4_2_i} << (i<<1));
             endcase                  
           end
//***************************计算C_4_2的第三项乘积（A_43 X A_3_2）**************************************
           for (i = 0;i <= 13;i = i+1 ) begin
             case(A_3_2_Booth[i])
                3'b000,3'b111:      C_4_2_Add3_mult[i] = 58'd0;
                3'b001,3'b010:      C_4_2_Add3_mult[i] = ({{30{A_4_3[27]}},A_4_3} << (i<<1));
                3'b011:             C_4_2_Add3_mult[i] = ({{30{A_4_3[27]}},A_4_3} << 1 << (i<<1));
                3'b100:             C_4_2_Add3_mult[i] = ({{30{A_4_3_i[27]}},A_4_3_i} << 1 << (i<<1));
                3'b101,3'b110:      C_4_2_Add3_mult[i] = ({{30{A_4_3_i[27]}},A_4_3_i} << (i<<1));
             endcase                  
           end
//***************************计算C_4_2的第四项乘积（A_44 X A_4_2）**************************************
           for (i = 0;i <= 13;i = i+1 ) begin
             case(A_4_2_Booth[i])
                3'b000,3'b111:      C_4_2_Add4_mult[i] = 58'd0;
                3'b001,3'b010:      C_4_2_Add4_mult[i] = ({{30{A_4_4[27]}},A_4_4} << (i<<1));
                3'b011:             C_4_2_Add4_mult[i] = ({{30{A_4_4[27]}},A_4_4} << 1 << (i<<1));
                3'b100:             C_4_2_Add4_mult[i] = ({{30{A_4_4_i[27]}},A_4_4_i} << 1 << (i<<1));
                3'b101,3'b110:      C_4_2_Add4_mult[i] = ({{30{A_4_4_i[27]}},A_4_4_i} << (i<<1));
             endcase                  
           end

/////////////////////////////////////////////////////////////////////////////////////////////////////////

//***************************计算C_4_3的第一项乘积（A_4_1 X A_1_3）**************************************
           for (i = 0;i <= 13;i = i+1 ) begin
             case(A_1_3_Booth[i])
                3'b000,3'b111:      C_4_3_Add1_mult[i] = 58'd0;
                3'b001,3'b010:      C_4_3_Add1_mult[i] = ({{30{A_4_1[27]}},A_4_1} << (i<<1));
                3'b011:             C_4_3_Add1_mult[i] = ({{30{A_4_1[27]}},A_4_1} << 1 << (i<<1));
                3'b100:             C_4_3_Add1_mult[i] = ({{30{A_4_1_i[27]}},A_4_1_i} << 1 << (i<<1));
                3'b101,3'b110:      C_4_3_Add1_mult[i] = ({{30{A_4_1_i[27]}},A_4_1_i} << (i<<1));
             endcase                  
           end
//***************************计算C_4_3的第二项乘积（A_42 X A_2_3）**************************************
           for (i = 0;i <= 13;i = i+1 ) begin
             case(A_2_3_Booth[i])
                3'b000,3'b111:      C_4_3_Add2_mult[i] = 58'd0;
                3'b001,3'b010:      C_4_3_Add2_mult[i] = ({{30{A_4_2[27]}},A_4_2} << (i<<1));
                3'b011:             C_4_3_Add2_mult[i] = ({{30{A_4_2[27]}},A_4_2} << 1 << (i<<1));
                3'b100:             C_4_3_Add2_mult[i] = ({{30{A_4_2_i[27]}},A_4_2_i} << 1 << (i<<1));
                3'b101,3'b110:      C_4_3_Add2_mult[i] = ({{30{A_4_2_i[27]}},A_4_2_i} << (i<<1));
             endcase                  
           end
//***************************计算C_4_3的第三项乘积（A_43 X A_3_3）**************************************
           for (i = 0;i <= 13;i = i+1 ) begin
             case(A_3_3_Booth[i])
                3'b000,3'b111:      C_4_3_Add3_mult[i] = 58'd0;
                3'b001,3'b010:      C_4_3_Add3_mult[i] = ({{30{A_4_3[27]}},A_4_3} << (i<<1));
                3'b011:             C_4_3_Add3_mult[i] = ({{30{A_4_3[27]}},A_4_3} << 1 << (i<<1));
                3'b100:             C_4_3_Add3_mult[i] = ({{30{A_4_3_i[27]}},A_4_3_i} << 1 << (i<<1));
                3'b101,3'b110:      C_4_3_Add3_mult[i] = ({{30{A_4_3_i[27]}},A_4_3_i} << (i<<1));
             endcase                  
           end
//***************************计算C_4_3的第四项乘积（A_44 X A_4_3）**************************************
           for (i = 0;i <= 13;i = i+1 ) begin
             case(A_4_3_Booth[i])
                3'b000,3'b111:      C_4_3_Add4_mult[i] = 58'd0;
                3'b001,3'b010:      C_4_3_Add4_mult[i] = ({{30{A_4_4[27]}},A_4_4} << (i<<1));
                3'b011:             C_4_3_Add4_mult[i] = ({{30{A_4_4[27]}},A_4_4} << 1 << (i<<1));
                3'b100:             C_4_3_Add4_mult[i] = ({{30{A_4_4_i[27]}},A_4_4_i} << 1 << (i<<1));
                3'b101,3'b110:      C_4_3_Add4_mult[i] = ({{30{A_4_4_i[27]}},A_4_4_i} << (i<<1));
             endcase                  
           end

/////////////////////////////////////////////////////////////////////////////////////////////////////////

//***************************计算C_4_4的第一项乘积（A_4_1 X A_1_4）**************************************
           for (i = 0;i <= 13;i = i+1 ) begin
             case(A_1_4_Booth[i])
                3'b000,3'b111:      C_4_4_Add1_mult[i] = 58'd0;
                3'b001,3'b010:      C_4_4_Add1_mult[i] = ({{30{A_4_1[27]}},A_4_1} << (i<<1));
                3'b011:             C_4_4_Add1_mult[i] = ({{30{A_4_1[27]}},A_4_1} << 1 << (i<<1));
                3'b100:             C_4_4_Add1_mult[i] = ({{30{A_4_1_i[27]}},A_4_1_i} << 1 << (i<<1));
                3'b101,3'b110:      C_4_4_Add1_mult[i] = ({{30{A_4_1_i[27]}},A_4_1_i} << (i<<1));
             endcase                  
           end
//***************************计算C_4_4的第二项乘积（A_42 X A_2_4）**************************************
           for (i = 0;i <= 13;i = i+1 ) begin
             case(A_2_4_Booth[i])
                3'b000,3'b111:      C_4_4_Add2_mult[i] = 58'd0;
                3'b001,3'b010:      C_4_4_Add2_mult[i] = ({{30{A_4_2[27]}},A_4_2} << (i<<1));
                3'b011:             C_4_4_Add2_mult[i] = ({{30{A_4_2[27]}},A_4_2} << 1 << (i<<1));
                3'b100:             C_4_4_Add2_mult[i] = ({{30{A_4_2_i[27]}},A_4_2_i} << 1 << (i<<1));
                3'b101,3'b110:      C_4_4_Add2_mult[i] = ({{30{A_4_2_i[27]}},A_4_2_i} << (i<<1));
             endcase                  
           end
//***************************计算C_4_4的第三项乘积（A_43 X A_3_4）**************************************
           for (i = 0;i <= 13;i = i+1 ) begin
             case(A_3_4_Booth[i])
                3'b000,3'b111:      C_4_4_Add3_mult[i] = 58'd0;
                3'b001,3'b010:      C_4_4_Add3_mult[i] = ({{30{A_4_3[27]}},A_4_3} << (i<<1));
                3'b011:             C_4_4_Add3_mult[i] = ({{30{A_4_3[27]}},A_4_3} << 1 << (i<<1));
                3'b100:             C_4_4_Add3_mult[i] = ({{30{A_4_3_i[27]}},A_4_3_i} << 1 << (i<<1));
                3'b101,3'b110:      C_4_4_Add3_mult[i] = ({{30{A_4_3_i[27]}},A_4_3_i} << (i<<1));
             endcase                  
           end
//***************************计算C_4_4的第四项乘积（A_44 X A_4_4）**************************************
           for (i = 0;i <= 13;i = i+1 ) begin
             case(A_4_4_Booth[i])
                3'b000,3'b111:      C_4_4_Add4_mult[i] = 58'd0;
                3'b001,3'b010:      C_4_4_Add4_mult[i] = ({{30{A_4_4[27]}},A_4_4} << (i<<1));
                3'b011:             C_4_4_Add4_mult[i] = ({{30{A_4_4[27]}},A_4_4} << 1 << (i<<1));
                3'b100:             C_4_4_Add4_mult[i] = ({{30{A_4_4_i[27]}},A_4_4_i} << 1 << (i<<1));
                3'b101,3'b110:      C_4_4_Add4_mult[i] = ({{30{A_4_4_i[27]}},A_4_4_i} << (i<<1));
             endcase                  
           end

        end
end

//计算结果矩阵元素的四项乘积



reg [57:0] C_1_4_Add1,C_1_4_Add2,C_1_4_Add3,C_1_4_Add4;


reg [57:0] C_2_1_Add1,C_2_1_Add2,C_2_1_Add3,C_2_1_Add4;
reg [57:0] C_2_2_Add1,C_2_2_Add2,C_2_2_Add3,C_2_2_Add4;
reg [57:0] C_2_3_Add1,C_2_3_Add2,C_2_3_Add3,C_2_3_Add4;
reg [57:0] C_2_4_Add1,C_2_4_Add2,C_2_4_Add3,C_2_4_Add4;


reg [57:0] C_3_1_Add1,C_3_1_Add2,C_3_1_Add3,C_3_1_Add4;
reg [57:0] C_3_2_Add1,C_3_2_Add2,C_3_2_Add3,C_3_2_Add4;
reg [57:0] C_3_3_Add1,C_3_3_Add2,C_3_3_Add3,C_3_3_Add4;
reg [57:0] C_3_4_Add1,C_3_4_Add2,C_3_4_Add3,C_3_4_Add4;


reg [57:0] C_4_1_Add1,C_4_1_Add2,C_4_1_Add3,C_4_1_Add4;
reg [57:0] C_4_2_Add1,C_4_2_Add2,C_4_2_Add3,C_4_2_Add4;
reg [57:0] C_4_3_Add1,C_4_3_Add2,C_4_3_Add3,C_4_3_Add4;
reg [57:0] C_4_4_Add1,C_4_4_Add2,C_4_4_Add3,C_4_4_Add4;

//组合逻辑给C中每个元素的每个乘积项赋值
integer j;
always  @(*) begin 
    C_1_1_Add1 = 0;C_1_1_Add2 = 0;C_1_1_Add3 = 0;C_1_1_Add4 = 0;
    C_1_2_Add1 = 0;C_1_2_Add2 = 0;C_1_2_Add3 = 0;C_1_2_Add4 = 0;
    C_1_3_Add1 = 0;C_1_3_Add2 = 0;C_1_3_Add3 = 0;C_1_3_Add4 = 0;

    C_1_4_Add1 = 0;C_1_4_Add2 = 0;C_1_4_Add3 = 0;C_1_4_Add4 = 0;

    C_2_1_Add1 = 0;C_2_1_Add2 = 0;C_2_1_Add3 = 0;C_2_1_Add4 = 0;
    C_2_2_Add1 = 0;C_2_2_Add2 = 0;C_2_2_Add3 = 0;C_2_2_Add4 = 0;
    C_2_3_Add1 = 0;C_2_3_Add2 = 0;C_2_3_Add3 = 0;C_2_3_Add4 = 0;
    C_2_4_Add1 = 0;C_2_4_Add2 = 0;C_2_4_Add3 = 0;C_2_4_Add4 = 0;

    C_3_1_Add1 = 0;C_3_1_Add2 = 0;C_3_1_Add3 = 0;C_3_1_Add4 = 0;
    C_3_2_Add1 = 0;C_3_2_Add2 = 0;C_3_2_Add3 = 0;C_3_2_Add4 = 0;
    C_3_3_Add1 = 0;C_3_3_Add2 = 0;C_3_3_Add3 = 0;C_3_3_Add4 = 0;
    C_3_4_Add1 = 0;C_3_4_Add2 = 0;C_3_4_Add3 = 0;C_3_4_Add4 = 0;

    C_4_1_Add1 = 0;C_4_1_Add2 = 0;C_4_1_Add3 = 0;C_4_1_Add4 = 0;
    C_4_2_Add1 = 0;C_4_2_Add2 = 0;C_4_2_Add3 = 0;C_4_2_Add4 = 0;
    C_4_3_Add1 = 0;C_4_3_Add2 = 0;C_4_3_Add3 = 0;C_4_3_Add4 = 0;
    C_4_4_Add1 = 0;C_4_4_Add2 = 0;C_4_4_Add3 = 0;C_4_4_Add4 = 0;



    for (j = 0;j <= 13;j = j+1 ) 
        begin
            C_1_1_Add1 = C_1_1_Add1 + C_1_1_Add1_mult[j];C_1_1_Add2 = C_1_1_Add2 + C_1_1_Add2_mult[j];C_1_1_Add3 = C_1_1_Add3 + C_1_1_Add3_mult[j];C_1_1_Add4 = C_1_1_Add4 + C_1_1_Add4_mult[j];
            C_1_2_Add1 = C_1_2_Add1 + C_1_2_Add1_mult[j];C_1_2_Add2 = C_1_2_Add2 + C_1_2_Add2_mult[j];C_1_2_Add3 = C_1_2_Add3 + C_1_2_Add3_mult[j];C_1_2_Add4 = C_1_2_Add4 + C_1_2_Add4_mult[j];
            C_1_3_Add1 = C_1_3_Add1 + C_1_3_Add1_mult[j];C_1_3_Add2 = C_1_3_Add2 + C_1_3_Add2_mult[j];C_1_3_Add3 = C_1_3_Add3 + C_1_3_Add3_mult[j];C_1_3_Add4 = C_1_3_Add4 + C_1_3_Add4_mult[j];
            C_1_4_Add1 = C_1_4_Add1 + C_1_4_Add1_mult[j];C_1_4_Add2 = C_1_4_Add2 + C_1_4_Add2_mult[j];C_1_4_Add3 = C_1_4_Add3 + C_1_4_Add3_mult[j];C_1_4_Add4 = C_1_4_Add4 + C_1_4_Add4_mult[j];
   
            C_2_1_Add1 = C_2_1_Add1 + C_2_1_Add1_mult[j];C_2_1_Add2 = C_2_1_Add2 + C_2_1_Add2_mult[j];C_2_1_Add3 = C_2_1_Add3 + C_2_1_Add3_mult[j];C_2_1_Add4 = C_2_1_Add4 + C_2_1_Add4_mult[j];
            C_2_2_Add1 = C_2_2_Add1 + C_2_2_Add1_mult[j];C_2_2_Add2 = C_2_2_Add2 + C_2_2_Add2_mult[j];C_2_2_Add3 = C_2_2_Add3 + C_2_2_Add3_mult[j];C_2_2_Add4 = C_2_2_Add4 + C_2_2_Add4_mult[j];
            C_2_3_Add1 = C_2_3_Add1 + C_2_3_Add1_mult[j];C_2_3_Add2 = C_2_3_Add2 + C_2_3_Add2_mult[j];C_2_3_Add3 = C_2_3_Add3 + C_2_3_Add3_mult[j];C_2_3_Add4 = C_2_3_Add4 + C_2_3_Add4_mult[j];
            C_2_4_Add1 = C_2_4_Add1 + C_2_4_Add1_mult[j];C_2_4_Add2 = C_2_4_Add2 + C_2_4_Add2_mult[j];C_2_4_Add3 = C_2_4_Add3 + C_2_4_Add3_mult[j];C_2_4_Add4 = C_2_4_Add4 + C_2_4_Add4_mult[j];

            C_3_1_Add1 = C_3_1_Add1 + C_3_1_Add1_mult[j];C_3_1_Add2 = C_3_1_Add2 + C_3_1_Add2_mult[j];C_3_1_Add3 = C_3_1_Add3 + C_3_1_Add3_mult[j];C_3_1_Add4 = C_3_1_Add4 + C_3_1_Add4_mult[j];
            C_3_2_Add1 = C_3_2_Add1 + C_3_2_Add1_mult[j];C_3_2_Add2 = C_3_2_Add2 + C_3_2_Add2_mult[j];C_3_2_Add3 = C_3_2_Add3 + C_3_2_Add3_mult[j];C_3_2_Add4 = C_3_2_Add4 + C_3_2_Add4_mult[j];
            C_3_3_Add1 = C_3_3_Add1 + C_3_3_Add1_mult[j];C_3_3_Add2 = C_3_3_Add2 + C_3_3_Add2_mult[j];C_3_3_Add3 = C_3_3_Add3 + C_3_3_Add3_mult[j];C_3_3_Add4 = C_3_3_Add4 + C_3_3_Add4_mult[j];
            C_3_4_Add1 = C_3_4_Add1 + C_3_4_Add1_mult[j];C_3_4_Add2 = C_3_4_Add2 + C_3_4_Add2_mult[j];C_3_4_Add3 = C_3_4_Add3 + C_3_4_Add3_mult[j];C_3_4_Add4 = C_3_4_Add4 + C_3_4_Add4_mult[j];

            C_4_1_Add1 = C_4_1_Add1 + C_4_1_Add1_mult[j];C_4_1_Add2 = C_4_1_Add2 + C_4_1_Add2_mult[j];C_4_1_Add3 = C_4_1_Add3 + C_4_1_Add3_mult[j];C_4_1_Add4 = C_4_1_Add4 + C_4_1_Add4_mult[j];
            C_4_2_Add1 = C_4_2_Add1 + C_4_2_Add1_mult[j];C_4_2_Add2 = C_4_2_Add2 + C_4_2_Add2_mult[j];C_4_2_Add3 = C_4_2_Add3 + C_4_2_Add3_mult[j];C_4_2_Add4 = C_4_2_Add4 + C_4_2_Add4_mult[j];
            C_4_3_Add1 = C_4_3_Add1 + C_4_3_Add1_mult[j];C_4_3_Add2 = C_4_3_Add2 + C_4_3_Add2_mult[j];C_4_3_Add3 = C_4_3_Add3 + C_4_3_Add3_mult[j];C_4_3_Add4 = C_4_3_Add4 + C_4_3_Add4_mult[j];
            C_4_4_Add1 = C_4_4_Add1 + C_4_4_Add1_mult[j];C_4_4_Add2 = C_4_4_Add2 + C_4_4_Add2_mult[j];C_4_4_Add3 = C_4_4_Add3 + C_4_4_Add3_mult[j];C_4_4_Add4 = C_4_4_Add4 + C_4_4_Add4_mult[j];

        end                         
end




//为结果赋值
always@(posedge clk)
begin
    if (rst)
        begin
            C_1_4 <= 58'd0;
            C_2_1 <= 58'd0;C_2_2 <= 58'd0;C_2_3 <= 58'd0;C_2_4 <= 58'd0;
            C_3_1 <= 58'd0;C_3_2 <= 58'd0;C_3_3 <= 58'd0;C_3_4 <= 58'd0;
            C_4_1 <= 58'd0;C_4_2 <= 58'd0;C_4_3 <= 58'd0;C_4_4 <= 58'd0;
        end
    else if(C_Others_Calcu_Start)
        begin
            C_1_4 <= C_1_4_Add1 + C_1_4_Add2 + C_1_4_Add3 + C_1_4_Add4;

            C_2_1 <= C_2_1_Add1 + C_2_1_Add2 + C_2_1_Add3 + C_2_1_Add4;
            C_2_2 <= C_2_2_Add1 + C_2_2_Add2 + C_2_2_Add3 + C_2_2_Add4;
            C_2_3 <= C_2_3_Add1 + C_2_3_Add2 + C_2_3_Add3 + C_2_3_Add4;
            C_2_4 <= C_2_4_Add1 + C_2_4_Add2 + C_2_4_Add3 + C_2_4_Add4;

            C_3_1 <= C_3_1_Add1 + C_3_1_Add2 + C_3_1_Add3 + C_3_1_Add4;
            C_3_2 <= C_3_2_Add1 + C_3_2_Add2 + C_3_2_Add3 + C_3_2_Add4;
            C_3_3 <= C_3_3_Add1 + C_3_3_Add2 + C_3_3_Add3 + C_3_3_Add4;
            C_3_4 <= C_3_4_Add1 + C_3_4_Add2 + C_3_4_Add3 + C_3_4_Add4;

            C_4_1 <= C_4_1_Add1 + C_4_1_Add2 + C_4_1_Add3 + C_4_1_Add4;
            C_4_2 <= C_4_2_Add1 + C_4_2_Add2 + C_4_2_Add3 + C_4_2_Add4;
            C_4_3 <= C_4_3_Add1 + C_4_3_Add2 + C_4_3_Add3 + C_4_3_Add4;
            C_4_4 <= C_4_4_Add1 + C_4_4_Add2 + C_4_4_Add3 + C_4_4_Add4;
                        
        end
end

reg C_Others_Calcu_Start_d;
always@(posedge clk)
begin             
    if (rst)begin
        C_Others_Calcu_finsh <= 1'd0;
        C_Others_Calcu_Start_d <= 1'd0;
    end
    else 
        begin
            if (C_Others_Calcu_Start)
                C_Others_Calcu_Start_d <= 1'd1;
            else
                C_Others_Calcu_Start_d <= 1'd0;
        end
      C_Others_Calcu_finsh <= C_Others_Calcu_Start_d;
end




















endmodule