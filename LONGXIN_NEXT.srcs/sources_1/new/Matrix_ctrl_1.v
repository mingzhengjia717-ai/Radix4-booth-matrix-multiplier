`timescale 1ns / 1ps

module Matrix_ctrl_1(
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

    // --- FSM 读状态定义 ---
    parameter Read_IDLE        = 4'd0; 
    parameter Read_READ_A      = 4'd1; 
    parameter Read_Wait        = 4'd2; //等待写入ext_sram结束
    parameter Read_Done        = 4'd3; //到达此状态意味100次计算完成

    // --- FSM 写状态定义 ---
    parameter Write_IDLE        = 4'd0; 
    parameter Write_C_1_1       = 4'd1; 
    parameter Wait_C_1_2        = 4'd2; 
    parameter Write_C_1_2       = 4'd3; 
    parameter Wait_C_1_3        = 4'd4; 
    parameter Write_C_1_3       = 4'd5; 
    parameter Wait_Others       = 4'd6; 
    parameter Write_Others      = 4'd7;
    parameter Write_Done        = 4'd8;//到达此状态意味100次计算完成 
    

    // 读SRAM 握手子状态
    parameter Read_FSM_REQ   = 1'b0; 
    parameter Read_FSM_WAIT  = 1'b1; 
    // 写SRAM 握手子状态
    parameter Write_FSM_REQ   = 1'b0; 
    parameter Write_FSM_WAIT  = 1'b1;    

    // --- RAM 地址和限制定义 ---
    parameter init_read_addr  = 32'h8000_0000;
    parameter init_write_addr = 32'h8040_0000;
    parameter loop_limit      = 7'd100;      // 循环次数 N=100

    // --- FSM 读状态寄存器 ---
    reg [3:0] Read_state, Read_next_state;
    // --- FSM 写状态寄存器 ---
    reg [3:0] Write_state, Write_next_state;


    
    // --- 内部标志位和计数器 ---
    reg        read_flag;                    
    reg [4:0]  read_cnt;         // 5-bit (0-15)
    reg [5:0]  write_cnt;        // 6-bit (0-31)
    reg        read_fsm_state;   
    reg        write_fsm_state;  
    
    // --- 循环计数器 ---
    reg [6:0] Read_loop_cnt;  // 7-bit, 计数 0 到 99 共 100 次
    reg [6:0] Write_loop_cnt;  // 7-bit, 计数 0 到 99 共 100 次

    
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
    
    //reg         matrix_i_valid;
    //wire        matrix_o_valid;
    //reg         matrix_calc_started; 

    // --- 顶层中间信号定义 (用于写入数据组合逻辑) ---
    reg [57:0] current_c_word; 
    reg [31:0] next_wdata;     
    
    // 【新增】符号位信号
    wire sign_bit;
    assign sign_bit = current_c_word[57];



//自定义控制信号//
    reg [31:0]Read_BaseAddr;
    //C_1_1相关：
    reg  C_1_1_Calcu_Start;
    wire  C_1_1_Calcu_finsh;
    //C_1_2相关：
    reg  C_1_2_Calcu_Start;
    wire  C_1_2_Calcu_finsh;    

    //C_1_3相关：
    reg  C_1_3_Calcu_Start;
    wire  C_1_3_Calcu_finsh;
    //C_Others
    reg  C_Others_Calcu_Start;
    wire  C_Others_Calcu_finsh; 
    
    reg  Write_Finsh;



//        reg C_Others_Calcu_finsh_d;//对写其他元素打一拍，防止写C_1_4时写入的低32位数是上一个结果矩阵C_1_4的低32位
//    
//    always @(posedge clk or posedge reset) begin
//        if (reset)
//            C_Others_Calcu_finsh_d <= 1'b0;
//        else
//            C_Others_Calcu_finsh_d <= C_Others_Calcu_finsh;
//    end

////////////////////////////////////////////状态机状态转换////////////////////////////////////////////////
    // --- FSM 状态机 (时序逻辑) ---
    always @(posedge clk) begin
        if (reset) begin
            Read_state <= Read_IDLE;
            Write_state <= Write_IDLE;
        end else begin
            Read_state <= Read_next_state;
            Write_state <= Write_next_state;
        end
    end

    // --- 读  FSM 状态机 (组合逻辑) ---
    always @(*) begin
        Read_next_state = Read_state;
        case (Read_state)
            Read_IDLE:        if (test_stage == 2'b01)          Read_next_state = Read_READ_A;
            Read_READ_A:      if (read_flag)                    Read_next_state = Read_Wait;
            Read_Wait:        
            begin
                if (Write_loop_cnt == 7'd100) 
                    Read_next_state = Read_Done;
                else if(Write_Finsh)
                    Read_next_state = Read_READ_A;
            end
            Read_Done:          Read_next_state = Read_Done;
            default:            Read_next_state = Read_IDLE;
        endcase
    end


    // --- 写  FSM 状态机 (组合逻辑) ---
    always @(*) begin
        Write_next_state = Write_state;
        case (Write_state)
            Write_IDLE:       if (C_1_1_Calcu_finsh)         Write_next_state = Write_C_1_1;
            Write_C_1_1:      if (write_cnt == 6'd2)         Write_next_state = Wait_C_1_2;
            Wait_C_1_2:       if (C_1_2_Calcu_finsh)         Write_next_state = Write_C_1_2;
            Write_C_1_2:      if (write_cnt == 6'd4)         Write_next_state = Wait_C_1_3;
            Wait_C_1_3:       if (C_1_3_Calcu_finsh)         Write_next_state = Write_C_1_3;
            Write_C_1_3:      if (write_cnt == 6'd6)         Write_next_state = Wait_Others;
            Wait_Others:      if (C_Others_Calcu_finsh)      Write_next_state = Write_Others;
            Write_Others:     
            begin
                if(Write_loop_cnt == 7'd100)    
                    Write_next_state = Write_Done;
                else if (Write_Finsh)               
                    Write_next_state = Write_IDLE;
            end
            Write_Done:     Write_next_state = Write_Done;
            default:                                         Write_next_state = Write_IDLE;
        endcase
    end
/////////////////////////////////////////////////////////////////////////////////////////////////////////

    // --- 读   状态机核心控制逻辑 (时序) ---
    always @(posedge clk) begin
        if (reset) begin
            // ** 复位所有控制信号和计数器 **
            req_base_ram    <= 1'b0;
            addr_base_ram   <= init_read_addr;
              
            read_flag       <= 1'b0;
              
            read_cnt        <= 5'd0;
            Read_loop_cnt   <= 7'd0; 
            read_fsm_state  <= Read_FSM_REQ;
            
            //matrix_i_valid      <= 1'b0;
            //matrix_calc_started <= 1'b0;

            //计算开始的标志信号
            C_1_1_Calcu_Start <= 1'b0;
            C_1_2_Calcu_Start <= 1'b0;
            C_1_3_Calcu_Start <= 1'b0;
            C_Others_Calcu_Start <= 1'b0;


            //每个矩阵的基地址
            Read_BaseAddr   <= init_read_addr;


            // ** 矩阵寄存器复位 **
            A_1_1_reg <= 28'd0; A_1_2_reg <= 28'd0; A_1_3_reg <= 28'd0; A_1_4_reg <= 28'd0;
            A_2_1_reg <= 28'd0; A_2_2_reg <= 28'd0; A_2_3_reg <= 28'd0; A_2_4_reg <= 28'd0;
            A_3_1_reg <= 28'd0; A_3_2_reg <= 28'd0; A_3_3_reg <= 28'd0; A_3_4_reg <= 28'd0;
            A_4_1_reg <= 28'd0; A_4_2_reg <= 28'd0; A_4_3_reg <= 28'd0; A_4_4_reg <= 28'd0;
            
        end else begin
            
            // --- 默认行为 ---
            req_base_ram <= 1'b0;
            read_flag <= 1'b0;
            C_1_1_Calcu_Start <= 1'b0;
            C_1_2_Calcu_Start <= 1'b0;
            C_1_3_Calcu_Start <= 1'b0;
            C_Others_Calcu_Start <= 1'b0;

            // --- FSM 状态行为 ---
            case (Read_state)
                Read_IDLE: begin
                    read_cnt <= 5'd0;
                    //matrix_calc_started <= 1'b0;
                    //wdata_ext_ram <= 32'd0; 
                end

                Read_READ_A: begin
                    if (read_fsm_state == Read_FSM_REQ) begin
                        req_base_ram <= 1'b1;
                        if (addr_ok_base_ram) begin
                            req_base_ram <= 1'b0;
                            read_fsm_state <= Read_FSM_WAIT;
                            
                        end
                    end 
                    else if (read_fsm_state == Read_FSM_WAIT) begin
                        if (data_ok_base_ram) begin
                           // addr_base_ram <= addr_base_ram + 32'h4; 
                            read_fsm_state <= Read_FSM_REQ;
                            req_base_ram <= 1'b1;
                            
                            // --- 锁存 A 矩阵数据 (完整赋值) ---
                            case (read_cnt)
                                5'd0:  begin A_1_1_reg <= rdata_base_ram[27:0];addr_base_ram <= Read_BaseAddr+32'h4; end
                                5'd1:  begin A_1_2_reg <= rdata_base_ram[27:0];addr_base_ram <= Read_BaseAddr+32'h8; end   
                                5'd2:  begin A_1_3_reg <= rdata_base_ram[27:0];addr_base_ram <= Read_BaseAddr+32'hC;end
                                5'd3:  begin A_1_4_reg <= rdata_base_ram[27:0];addr_base_ram <= Read_BaseAddr+32'h10;end
                            //读第1列  begin 
                                5'd4:  begin A_2_1_reg <= rdata_base_ram[27:0];addr_base_ram <= Read_BaseAddr+32'h20;end
                                5'd5:  begin A_3_1_reg <= rdata_base_ram[27:0];addr_base_ram <= Read_BaseAddr+32'h30;end
                                5'd6:  begin A_4_1_reg <= rdata_base_ram[27:0];addr_base_ram <= Read_BaseAddr+32'h14;
                                             C_1_1_Calcu_Start <= 1'b1;//C_1_1可以计算，拉高此信号，此信号为一个脉冲，拉高一个周期
                                        end
                            //读第2列  begin 
                                5'd7:  begin A_2_2_reg <= rdata_base_ram[27:0];addr_base_ram <= Read_BaseAddr+32'h24;end
                                5'd8:  begin A_3_2_reg <= rdata_base_ram[27:0];addr_base_ram <= Read_BaseAddr+32'h34;end
                                5'd9:  begin A_4_2_reg <= rdata_base_ram[27:0];addr_base_ram <= Read_BaseAddr+32'h18;
                                             C_1_2_Calcu_Start <= 1'b1;//C_1_2可以计算，拉高此信号，此信号为一个脉冲，拉高一个周期
                                        end
                            //读第3列  begin 
                                5'd10: begin A_2_3_reg <= rdata_base_ram[27:0];addr_base_ram <= Read_BaseAddr+32'h28;end
                                5'd11: begin A_3_3_reg <= rdata_base_ram[27:0];addr_base_ram <= Read_BaseAddr+32'h38;end
                                5'd12: begin A_4_3_reg <= rdata_base_ram[27:0];addr_base_ram <= Read_BaseAddr+32'h1C;
                                             C_1_3_Calcu_Start <= 1'b1;//C_1_3可以计算，拉高此信号，此信号为一个脉冲，拉高一个周期
                                end
                            //读第4列  begin   
                                5'd13: begin A_2_4_reg <= rdata_base_ram[27:0];addr_base_ram <= Read_BaseAddr+32'h2C;end
                                5'd14: begin A_3_4_reg <= rdata_base_ram[27:0];addr_base_ram <= Read_BaseAddr+32'h3C;end
                                5'd15: begin A_4_4_reg <= rdata_base_ram[27:0];Read_BaseAddr <= Read_BaseAddr+32'h40;addr_base_ram <= Read_BaseAddr+32'h40;
                                              C_Others_Calcu_Start <= 1'b1;                                          //记得定义`下个矩阵首元素的地址
                                end                                     //将矩阵的基地址定义为下个矩阵的首元素,拉高计算剩余元素的开始信号
                                                                        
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
                Read_Wait:begin
                    read_cnt <= 5'd0;

                end
                Read_Done:begin
                    
                end
            endcase
        end 
    end 



    // --- 写 状态机的核心控制逻辑 (时序) ---
    always @(posedge clk) begin
        if (reset) begin
            // ** 复位所有控制信号和计数器 **
            req_ext_ram   <= 1'b0;
            addr_ext_ram  <= init_write_addr;
            wdata_ext_ram <= 32'd0;
            
            
            write_cnt     <= 6'd0;
            Write_loop_cnt      <= 7'd0; 
            write_fsm_state <= Write_FSM_REQ;
            
            Write_Finsh <= 1'd0;//将整个结果矩阵全部写完的标志信号

            
        end else begin
            
            // --- 默认行为 ---
            req_ext_ram  <= 1'b0;

            Write_Finsh <= 1'd0;
            
            // --- 写  FSM 状态行为 ---
            case (Write_state)
                Write_IDLE: begin
                    write_cnt <= 6'd0;
                end

                Write_C_1_1: begin
                    wdata_ext_ram <= next_wdata;
                    //write_cnt <= write_cnt + 1'd1;
                    if (write_fsm_state == Write_FSM_REQ) begin
                        //req_ext_ram <= 1'b1;
                        if(Write_state == Write_next_state)
                            req_ext_ram <= 1'b1;//防止写状态切换时误触发写SRAM控制器!!
                        else
                            req_ext_ram <= 1'b0;
                        
                        if (addr_ok_ext_ram) begin
                            req_ext_ram <= 1'b0;
                            write_fsm_state <= Write_FSM_WAIT;
                        end
                    end
                    else if (write_fsm_state == Write_FSM_WAIT) begin
                        if (data_ok_ext_ram) begin
                            addr_ext_ram <= addr_ext_ram + 32'h4; 
                            write_fsm_state <= Write_FSM_REQ;
                            write_cnt <= write_cnt + 1'd1;
                            req_ext_ram <= 1'b1;
                        end                    
                end 
            end
                Wait_C_1_2:begin
            
                end
                
                Write_C_1_2:begin
                    wdata_ext_ram <= next_wdata;
                    //write_cnt <= write_cnt + 1'd1;
                    if (write_fsm_state == Write_FSM_REQ) begin
                        //req_ext_ram <= 1'b1;
                        if(Write_state == Write_next_state)
                            req_ext_ram <= 1'b1;//防止写状态切换时误触发写SRAM控制器!!
                        else
                            req_ext_ram <= 1'b0;
                        
                        if (addr_ok_ext_ram) begin
                            req_ext_ram <= 1'b0;
                            write_fsm_state <= Write_FSM_WAIT;
                        end
                    end
                    else if (write_fsm_state == Write_FSM_WAIT) begin
                        if (data_ok_ext_ram) begin
                            addr_ext_ram <= addr_ext_ram + 32'h4; 
                            write_fsm_state <= Write_FSM_REQ;
                            write_cnt <= write_cnt + 1'd1;
                            req_ext_ram <= 1'b1;
                        end                    
                end                    
            end
                Wait_C_1_3:begin
            
                end

                Write_C_1_3:begin
                    wdata_ext_ram <= next_wdata;
                    //write_cnt <= write_cnt + 1'd1;
                    if (write_fsm_state == Write_FSM_REQ) begin
                        //req_ext_ram <= 1'b1;
                        if(Write_state == Write_next_state)
                            req_ext_ram <= 1'b1;//防止写状态切换时误触发写SRAM控制器!!
                        else
                            req_ext_ram <= 1'b0;
                        
                        if (addr_ok_ext_ram) begin
                            req_ext_ram <= 1'b0;
                            write_fsm_state <= Write_FSM_WAIT;
                        end
                    end
                    else if (write_fsm_state == Write_FSM_WAIT) begin
                        if (data_ok_ext_ram) begin
                            addr_ext_ram <= addr_ext_ram + 32'h4; 
                            write_fsm_state <= Write_FSM_REQ;
                            write_cnt <= write_cnt + 1'd1;
                            req_ext_ram <= 1'b1;
                        end                    
                    end                                        
                end

                Wait_Others:begin
                    
                end

                Write_Others:begin
                    wdata_ext_ram <= next_wdata;

                    if (write_fsm_state == Write_FSM_REQ) begin
                        //req_ext_ram <= 1'b1;
                        if(Write_state == Write_next_state)
                            req_ext_ram <= 1'b1;//防止写状态切换时误触发写SRAM控制器!!
                        else
                            req_ext_ram <= 1'b0;
                        
                        if (addr_ok_ext_ram) begin
                            req_ext_ram <= 1'b0;
                            write_fsm_state <= Write_FSM_WAIT;
                        end
                    end
                    else if (write_fsm_state == Write_FSM_WAIT) begin
                        if (data_ok_ext_ram) begin
                            addr_ext_ram <= addr_ext_ram + 32'h4; 
                            write_fsm_state <= Write_FSM_REQ;
                            req_ext_ram <= 1'b1;
                            if(write_cnt == 6'd31)begin
                                Write_Finsh <= 1'b1;
                                Write_loop_cnt <= Write_loop_cnt + 1'b1;
                            end
                            else
                                write_cnt <= write_cnt + 1'd1;
                        end                    
                    end                                            
                end
                Write_Done:begin
                    
                end
            endcase
        end 
    end


//对结果寄存器赋值
    always @(posedge clk) begin
    if (reset) begin
        C_1_1_reg <= 0; C_1_2_reg <= 0; C_1_3_reg <= 0; C_1_4_reg <= 0;
        C_2_1_reg <= 0; C_2_2_reg <= 0; C_2_3_reg <= 0; C_2_4_reg <= 0;
        C_3_1_reg <= 0; C_3_2_reg <= 0; C_3_3_reg <= 0; C_3_4_reg <= 0;
        C_4_1_reg <= 0; C_4_2_reg <= 0; C_4_3_reg <= 0; C_4_4_reg <= 0;
    end
    else if(C_1_1_Calcu_finsh)
        C_1_1_reg <= C_1_1_wire;
    else if(C_1_2_Calcu_finsh)
        C_1_2_reg <= C_1_2_wire;
    else if(C_1_3_Calcu_finsh)
        C_1_3_reg <= C_1_3_wire;
    else if(C_Others_Calcu_finsh)
        begin
            C_1_4_reg <= C_1_4_wire;
            C_2_1_reg <= C_2_1_wire; C_2_2_reg <= C_2_2_wire; C_2_3_reg <= C_2_3_wire; C_2_4_reg <= C_2_4_wire;
            C_3_1_reg <= C_3_1_wire; C_3_2_reg <= C_3_2_wire; C_3_3_reg <= C_3_3_wire; C_3_4_reg <= C_3_4_wire;
            C_4_1_reg <= C_4_1_wire; C_4_2_reg <= C_4_2_wire; C_4_3_reg <= C_4_3_wire; C_4_4_reg <= C_4_4_wire;
        end
    
    end


    // --- 组合逻辑 1: 选择 58 位结果 (保持不变) ---
    always @(*) begin
        current_c_word = 58'd0; 

        // write_cnt[5:1] 对应 C 矩阵的 16 个元素 (0-15)
        case (write_cnt[5:1]) //每两个cnt current_c_word才会改变一次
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
        assign test_done = (Write_state == Write_Done);

    // --- 实例化 4x4 矩阵乘法器 ---
    Matrix_multiplier_1 Matrix_multiplier_1_inst (
        .clk     (clk),
        .rst   (reset), 

        // 矩阵 A 输入
        .A_1_1(A_1_1_reg), .A_1_2(A_1_2_reg), .A_1_3(A_1_3_reg), .A_1_4(A_1_4_reg),
        .A_2_1(A_2_1_reg), .A_2_2(A_2_2_reg), .A_2_3(A_2_3_reg), .A_2_4(A_2_4_reg),
        .A_3_1(A_3_1_reg), .A_3_2(A_3_2_reg), .A_3_3(A_3_3_reg), .A_3_4(A_3_4_reg),
        .A_4_1(A_4_1_reg), .A_4_2(A_4_2_reg), .A_4_3(A_4_3_reg), .A_4_4(A_4_4_reg),

        // 控制信号
        //.i_valid (matrix_i_valid),
        //.o_valid (matrix_o_valid),

        //自定义控制信号
        .C_1_1_Calcu_Start(C_1_1_Calcu_Start),
        .C_1_1_Calcu_finsh(C_1_1_Calcu_finsh),

        .C_1_2_Calcu_Start(C_1_2_Calcu_Start),
        .C_1_2_Calcu_finsh(C_1_2_Calcu_finsh),

        .C_1_3_Calcu_Start(C_1_3_Calcu_Start),
        .C_1_3_Calcu_finsh(C_1_3_Calcu_finsh),

        .C_Others_Calcu_Start(C_Others_Calcu_Start),
        .C_Others_Calcu_finsh(C_Others_Calcu_finsh),

        // 矩阵 C 输出
        .C_1_1(C_1_1_wire), .C_1_2(C_1_2_wire), .C_1_3(C_1_3_wire), .C_1_4(C_1_4_wire),
        .C_2_1(C_2_1_wire), .C_2_2(C_2_2_wire), .C_2_3(C_2_3_wire), .C_2_4(C_2_4_wire),
        .C_3_1(C_3_1_wire), .C_3_2(C_3_2_wire), .C_3_3(C_3_3_wire), .C_3_4(C_3_4_wire),
        .C_4_1(C_4_1_wire), .C_4_2(C_4_2_wire), .C_4_3(C_4_3_wire), .C_4_4(C_4_4_wire)
    );

endmodule