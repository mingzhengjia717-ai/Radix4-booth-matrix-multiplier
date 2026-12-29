`timescale 1ns / 1ps

module Matrix_ctrl(
    input wire clk,
    input wire reset, 

    // BaseRAM (Read)
    output reg         req_base_ram,
    output reg  [31:0] addr_base_ram,
    input  wire [31:0] rdata_base_ram,
    input  wire        addr_ok_base_ram,
    input  wire        data_ok_base_ram,

    // ExtRAM (Write)
    output reg         req_ext_ram,
    output reg  [31:0] addr_ext_ram,
    output reg  [31:0] wdata_ext_ram,
    input  wire        addr_ok_ext_ram,
    input  wire        data_ok_ext_ram,

    // Test Control
    input  wire [ 1:0] test_stage, 
    output wire        test_done  // 最终的计算完成信号 (100次循环后置高)
);

    // --- FSM 状态定义 ---
    parameter S_IDLE        = 4'd0; 
    parameter S_READ_A      = 4'd1; 
    parameter S_CALCU       = 4'd2; 
    parameter S_WRITE_C     = 4'd3; 
    parameter S_CHECK_LOOP  = 4'd4;  // 检查循环计数的新状态
    parameter S_DONE        = 4'd5;  // 最终完成状态

    // RAM 握手子状态
    parameter FSM_REQ   = 1'b0; 
    parameter FSM_WAIT  = 1'b1; 
    
    // --- RAM 地址和限制定义 ---
    parameter init_read_addr  = 32'h8000_0000;
    parameter init_write_addr = 32'h8040_0000;
    parameter loop_limit      = 7'd100;      // 循环次数 N=100

    // --- FSM 状态寄存器 ---
    reg [3:0] state, next_state;

    // --- 内部标志位和计数器 ---
    reg        read_flag;        
    reg        mul_flag;         
    reg        write_flag;       
    reg [4:0]  read_cnt;         // 5-bit (0-15)
    reg [5:0]  write_cnt;        // 6-bit (0-31)
    reg        read_fsm_state;   
    reg        write_fsm_state;  
    
    // --- 循环计数器 ---
    reg [6:0] loop_cnt;  // 7-bit, 计数 0 到 99 共 100 次

    // --- 矩阵 A 存储 (16 个 28-bit 寄存器) ---
    reg [27:0] A_1_1_reg, A_1_2_reg, A_1_3_reg, A_1_4_reg;
    reg [27:0] A_2_1_reg, A_2_2_reg, A_2_3_reg, A_2_4_reg;
    reg [27:0] A_3_1_reg, A_3_2_reg, A_3_3_reg, A_3_4_reg;
    reg [27:0] A_4_1_reg, A_4_2_reg, A_4_3_reg, A_4_4_reg;

    // --- 矩阵 C 存储 (16 个 58-bit 寄存器) ---
    reg [57:0] C_1_1_reg, C_1_2_reg, C_1_3_reg, C_1_4_reg;
    reg [57:0] C_2_1_reg, C_2_2_reg, C_2_3_reg, C_2_4_reg;
    reg [57:0] C_3_1_reg, C_3_2_reg, C_3_3_reg, C_3_4_reg;
    reg [57:0] C_4_1_reg, C_4_2_reg, C_4_3_reg, C_4_4_reg;

    // --- 矩阵乘法器接口 (Wire) ---
    wire [57:0] C_1_1_wire, C_1_2_wire, C_1_3_wire, C_1_4_wire;
    wire [57:0] C_2_1_wire, C_2_2_wire, C_2_3_wire, C_2_4_wire;
    wire [57:0] C_3_1_wire, C_3_2_wire, C_3_3_wire, C_3_4_wire;
    wire [57:0] C_4_1_wire, C_4_2_wire, C_4_3_wire, C_4_4_wire;
    
    reg         matrix_i_valid;
    wire        matrix_o_valid;
    reg         matrix_calc_started; 

    // --- 顶层中间信号定义 (用于写入数据组合逻辑) ---
    reg [57:0] current_c_word; 
    reg [31:0] next_wdata;     
    
    // 【新增】符号位信号
    wire sign_bit;
    assign sign_bit = current_c_word[57];


    // --- FSM 状态机 (时序逻辑) ---
    always @(posedge clk) begin
        if (reset) begin
            state <= S_IDLE;
        end else begin
            state <= next_state;
        end
    end

    // --- FSM 状态机 (组合逻辑) ---
    always @(*) begin
        next_state = state;
        case (state)
            S_IDLE:        if (test_stage == 2'b01) next_state = S_READ_A;
            S_READ_A:      if (read_flag)           next_state = S_CALCU;
            S_CALCU:       if (mul_flag)            next_state = S_WRITE_C;
            S_WRITE_C:     if (write_flag)          next_state = S_CHECK_LOOP; 
            S_CHECK_LOOP:  if (loop_cnt < loop_limit - 7'd1) next_state = S_READ_A; 
                           else                           next_state = S_DONE;     
            S_DONE:        next_state = S_DONE;        
            default:       next_state = S_IDLE;
        endcase
    end

    // --- 核心控制逻辑 (时序) ---
    always @(posedge clk) begin
        if (reset) begin
            // ** 复位所有控制信号和计数器 **
            req_base_ram  <= 1'b0;
            req_ext_ram   <= 1'b0;
            addr_base_ram <= init_read_addr;
            addr_ext_ram  <= init_write_addr;
            wdata_ext_ram <= 32'd0;
            
            read_flag     <= 1'b0;
            mul_flag      <= 1'b0;
            write_flag    <= 1'b0;
            
            read_cnt      <= 5'd0;
            write_cnt     <= 6'd0;
            loop_cnt      <= 7'd0; 
            read_fsm_state  <= FSM_REQ;
            write_fsm_state <= FSM_REQ;
            
            matrix_i_valid      <= 1'b0;
            matrix_calc_started <= 1'b0;

            // ** 矩阵寄存器复位 **
            A_1_1_reg <= 28'd0; A_1_2_reg <= 28'd0; A_1_3_reg <= 28'd0; A_1_4_reg <= 28'd0;
            A_2_1_reg <= 28'd0; A_2_2_reg <= 28'd0; A_2_3_reg <= 28'd0; A_2_4_reg <= 28'd0;
            A_3_1_reg <= 28'd0; A_3_2_reg <= 28'd0; A_3_3_reg <= 28'd0; A_3_4_reg <= 28'd0;
            A_4_1_reg <= 28'd0; A_4_2_reg <= 28'd0; A_4_3_reg <= 28'd0; A_4_4_reg <= 28'd0;
            
            C_1_1_reg <= 58'd0; C_1_2_reg <= 58'd0; C_1_3_reg <= 58'd0; C_1_4_reg <= 58'd0;
            C_2_1_reg <= 58'd0; C_2_2_reg <= 58'd0; C_2_3_reg <= 58'd0; C_2_4_reg <= 58'd0;
            C_3_1_reg <= 58'd0; C_3_2_reg <= 58'd0; C_3_3_reg <= 58'd0; C_3_4_reg <= 58'd0;
            C_4_1_reg <= 58'd0; C_4_2_reg <= 58'd0; C_4_3_reg <= 58'd0; C_4_4_reg <= 58'd0;
            
        end else begin
            
            // --- 默认行为 ---
            req_base_ram <= 1'b0;
            req_ext_ram  <= 1'b0;
            matrix_i_valid <= 1'b0;

            if (next_state != state) begin
                read_flag  <= 1'b0;
                mul_flag   <= 1'b0;
                write_flag <= 1'b0;
            end
            
            // ** FSM 状态切换时的特殊处理 (修复 matrix_i_valid 触发问题) **
            if (state == S_READ_A && next_state == S_CALCU) begin
                // 当读取完成并切换到 S_CALCU 时，重置计算标志，以确保能触发 matrix_i_valid 脉冲
                matrix_calc_started <= 1'b0;
            end

            // --- FSM 状态行为 ---
            case (state)
                S_IDLE: begin
                    read_cnt <= 5'd0;
                    write_cnt <= 6'd0;
                    loop_cnt <= 7'd0;
                    matrix_calc_started <= 1'b0;
                    wdata_ext_ram <= 32'd0; 
                end

                S_READ_A: begin
                    if (read_fsm_state == FSM_REQ) begin
                        req_base_ram <= 1'b1;
                        if (addr_ok_base_ram) begin
                            req_base_ram <= 1'b0;
                            read_fsm_state <= FSM_WAIT;
                        end
                    end 
                    else if (read_fsm_state == FSM_WAIT) begin
                        if (data_ok_base_ram) begin
                            addr_base_ram <= addr_base_ram + 32'h4; 
                            read_fsm_state <= FSM_REQ;
                            req_base_ram <= 1'b1;/////////////////////////////////////新增
                            
                            // --- 锁存 A 矩阵数据 (完整赋值) ---
                            case (read_cnt)
                                5'd0:  A_1_1_reg <= rdata_base_ram[27:0];
                                5'd1:  A_1_2_reg <= rdata_base_ram[27:0];
                                5'd2:  A_1_3_reg <= rdata_base_ram[27:0];
                                5'd3:  A_1_4_reg <= rdata_base_ram[27:0];
                                5'd4:  A_2_1_reg <= rdata_base_ram[27:0];
                                5'd5:  A_2_2_reg <= rdata_base_ram[27:0];
                                5'd6:  A_2_3_reg <= rdata_base_ram[27:0];
                                5'd7:  A_2_4_reg <= rdata_base_ram[27:0];
                                5'd8:  A_3_1_reg <= rdata_base_ram[27:0];
                                5'd9:  A_3_2_reg <= rdata_base_ram[27:0];
                                5'd10: A_3_3_reg <= rdata_base_ram[27:0];
                                5'd11: A_3_4_reg <= rdata_base_ram[27:0];
                                5'd12: A_4_1_reg <= rdata_base_ram[27:0];
                                5'd13: A_4_2_reg <= rdata_base_ram[27:0];
                                5'd14: A_4_3_reg <= rdata_base_ram[27:0];
                                5'd15: A_4_4_reg <= rdata_base_ram[27:0];
                                default: ; 
                            endcase

                            if (read_cnt == 5'd15) begin
                                read_flag <= 1'b1; 
                            end else begin
                                read_cnt <= read_cnt + 1;
                            end
                        end
                    end
                end 

                S_CALCU: begin
                    if (!matrix_calc_started) begin
                        matrix_i_valid <= 1'b1; // 触发计算 (脉冲)
                        matrix_calc_started <= 1'b1;
                    end
                    
                    if (matrix_o_valid) begin
                        mul_flag <= 1'b1; 
                        
                        // --- 锁存 C 矩阵结果 (完整赋值) ---
                        C_1_1_reg <= C_1_1_wire; C_1_2_reg <= C_1_2_wire; C_1_3_reg <= C_1_3_wire; C_1_4_reg <= C_1_4_wire;
                        C_2_1_reg <= C_2_1_wire; C_2_2_reg <= C_2_2_wire; C_2_3_reg <= C_2_3_wire; C_2_4_reg <= C_2_4_wire;
                        C_3_1_reg <= C_3_1_wire; C_3_2_reg <= C_3_2_wire; C_3_3_reg <= C_3_3_wire; C_3_4_reg <= C_3_4_wire;
                        C_4_1_reg <= C_4_1_wire; C_4_2_reg <= C_4_2_wire; C_4_3_reg <= C_4_3_wire; C_4_4_reg <= C_4_4_wire;
                    end
                end 

                S_WRITE_C: begin
                    wdata_ext_ram <= next_wdata;
                    
                    if (write_fsm_state == FSM_REQ) begin
                        req_ext_ram <= 1'b1;
                        
                        if (addr_ok_ext_ram) begin
                            req_ext_ram <= 1'b0;
                            write_fsm_state <= FSM_WAIT;
                        end
                    end
                    else if (write_fsm_state == FSM_WAIT) begin
                        if (data_ok_ext_ram) begin
                            addr_ext_ram <= addr_ext_ram + 32'h4; 
                            write_fsm_state <= FSM_REQ;
                            req_ext_ram <= 1'b1;/////////////////////////////新增
                            
                            if (write_cnt == 6'd31) begin 
                                write_flag <= 1'b1; 
                            end else begin
                                write_cnt <= write_cnt + 1;
                            end
                        end
                    end
                end 
                
                S_CHECK_LOOP: begin
                    if (loop_cnt < loop_limit - 7'd1) begin 
                        loop_cnt <= loop_cnt + 7'd1;
                        
                        // 地址自动累加已在 S_READ_A/S_WRITE_C 中完成，此处只重置计数器
                        read_cnt <= 5'd0;   
                        write_cnt <= 6'd0;  
                        read_fsm_state <= FSM_REQ; 
                        write_fsm_state <= FSM_REQ; 
                    end 
                end

                S_DONE: begin
                    req_base_ram  <= 1'b0;
                    req_ext_ram   <= 1'b0;
                    wdata_ext_ram <= 32'd0;
                end
                
                default: begin
                    wdata_ext_ram <= 32'd0;
                end
            endcase
        end 
    end 


    // --- 组合逻辑 1: 选择 58 位结果 (保持不变) ---
    always @(*) begin
        current_c_word = 58'd0; 

        // write_cnt[5:1] 对应 C 矩阵的 16 个元素 (0-15)
        case (write_cnt[5:1]) 
            5'd0:  current_c_word = C_1_1_reg;
            5'd1:  current_c_word = C_1_2_reg;
            5'd2:  current_c_word = C_1_3_reg;
            5'd3:  current_c_word = C_1_4_reg;
            5'd4:  current_c_word = C_2_1_reg;
            5'd5:  current_c_word = C_2_2_reg;
            5'd6:  current_c_word = C_2_3_reg;
            5'd7:  current_c_word = C_2_4_reg;
            5'd8:  current_c_word = C_3_1_reg;
            5'd9:  current_c_word = C_3_2_reg;
            5'd10: current_c_word = C_3_3_reg;
            5'd11: current_c_word = C_3_4_reg;
            5'd12: current_c_word = C_4_1_reg;
            5'd13: current_c_word = C_4_2_reg;
            5'd14: current_c_word = C_4_3_reg;
            5'd15: current_c_word = C_4_4_reg;
            default: current_c_word = 58'd0;
        endcase
    end

    // --- 组合逻辑 2: 从选定的 58 位中选择 32 位给 next_wdata (包含符号位填充) ---
    always @(*) begin
        // write_cnt[0] 选择高低位
        if (write_cnt[0] == 1'b0) begin
            // 第一次写入：低 32 位 [31:0]
            next_wdata = current_c_word[31:0];  
        end else begin
            // 第二次写入：高 32 位 [63:32]
            // 需要用符号位 (sign_bit) 填充 6 位 (31 down to 26)
            next_wdata = {
                {6{sign_bit}},             // 符号位填充
                current_c_word[57:32]      // 有效数据
            };
        end
    end


    // --- 结束信号 ---
        assign test_done = (state == S_DONE);

    // --- 实例化 4x4 矩阵乘法器 ---
    Matrix_multiplier_short_calcu Matrix_multiplier_inst (
        .clk     (clk),
        .rst_n   (reset), 

        // 矩阵 A 输入
        .A_1_1(A_1_1_reg), .A_1_2(A_1_2_reg), .A_1_3(A_1_3_reg), .A_1_4(A_1_4_reg),
        .A_2_1(A_2_1_reg), .A_2_2(A_2_2_reg), .A_2_3(A_2_3_reg), .A_2_4(A_2_4_reg),
        .A_3_1(A_3_1_reg), .A_3_2(A_3_2_reg), .A_3_3(A_3_3_reg), .A_3_4(A_3_4_reg),
        .A_4_1(A_4_1_reg), .A_4_2(A_4_2_reg), .A_4_3(A_4_3_reg), .A_4_4(A_4_4_reg),

        // 控制信号
        .i_valid (matrix_i_valid),
        .o_valid (matrix_o_valid),

        // 矩阵 C 输出
        .C_1_1(C_1_1_wire), .C_1_2(C_1_2_wire), .C_1_3(C_1_3_wire), .C_1_4(C_1_4_wire),
        .C_2_1(C_2_1_wire), .C_2_2(C_2_2_wire), .C_2_3(C_2_3_wire), .C_2_4(C_2_4_wire),
        .C_3_1(C_3_1_wire), .C_3_2(C_3_2_wire), .C_3_3(C_3_3_wire), .C_3_4(C_3_4_wire),
        .C_4_1(C_4_1_wire), .C_4_2(C_4_2_wire), .C_4_3(C_4_3_wire), .C_4_4(C_4_4_wire)
    );

endmodule