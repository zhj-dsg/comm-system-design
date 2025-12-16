function x_recon = alaw_expand(encoded_bits)
% ALAW_EXPAND A律13折线扩张解码
%
% 功能描述:
%   实现 A律压缩的逆过程 (扩张解码)。将8位PCM码还原为归一化的
%   模拟信号值。该函数与 alaw_compress 互为逆运算，用于接收端
%   恢复原始信号。
%
% 调用格式:
%   x_recon = alaw_expand(encoded_bits)
%
% 输入参数:
%   encoded_bits - 串行二进制比特流 (1×N 向量)
%                  长度必须是8的倍数，每8位对应一个采样点
%                  通常由 alaw_compress 的输出展平得到:
%                  encoded_bits = reshape(code', 1, [])
%
% 输出参数:
%   x_recon - 重建的信号值向量 (M×1，其中 M = N/8)
%             归一化到 -1 ~ +1 范围
%
% 8位PCM码格式:
%   ┌───┬───┬───┬───┬───┬───┬───┬───┐
%   │ S │S1 │S2 │S3 │Q1 │Q2 │Q3 │Q4 │
%   └───┴───┴───┴───┴───┴───┴───┴───┘
%     ↑   └────┬────┘ └─────┬─────┘
%   符号位   段落码(0-7)   段内码(0-15)
%
% 解码过程:
%   1. 将串行比特流重组为 M×8 矩阵
%   2. 对每个8位码字:
%      a. 提取符号位 (第1位)
%      b. 提取段落码 (第2-4位) → 确定段落号
%      c. 提取段内码 (第5-8位) → 确定量化级别
%      d. 根据段落号查表获取步长和起始值
%      e. 重建信号值 = 起始值 + 量化级×步长 + 步长/2
%      f. 根据符号位恢复正负
%
% 13折线参数表:
%   段落号 |  起始值  |  量化步长
%   -------|----------|----------
%     0    |    0     |  1/2048
%     1    |  1/128   |  1/2048   ← 与段落0斜率相同
%     2    |  1/64    |  1/1024
%     3    |  1/32    |  1/512
%     4    |  1/16    |  1/256
%     5    |  1/8     |  1/128
%     6    |  1/4     |  1/64
%     7    |  1/2     |  1/32
%
% 使用示例:
%   % 编码后解码验证
%   x_orig = [0.1, -0.5, 0.8, -0.02];
%   [code, ~] = alaw_compress(x_orig);
%   serial_bits = reshape(code', 1, []);
%   x_recon = alaw_expand(serial_bits);
%   
%   % 比较原始值和重建值
%   disp('原始值:'); disp(x_orig);
%   disp('重建值:'); disp(x_recon');
%
% 相关函数:
%   alaw_compress - A律压缩编码 (与本函数互逆)
%
% 参考标准:
%   ITU-T G.711 - PCM of Voice Frequencies
%
% 作者: CommSystemDesign 项目组
% 版本: 1.0
% 日期: 2024-12

    % === 1. 重组比特流为矩阵 ===
    % 将串行比特流按每8位一组重新排列
    len = length(encoded_bits) / 8;  % 采样点数量
    bits = reshape(encoded_bits, 8, len)';  % 转换为 M×8 矩阵
    
    % 预分配输出数组
    x_recon = zeros(len, 1);
    
    % === 2. 逐个码字解码 ===
    for i = 1:len
        % 获取当前码字 (8位)
        row = bits(i, :);
        
        % 提取各字段
        sign_bit = row(1);      % 符号位 (1=正, 0=负)
        seg_bin = row(2:4);     % 段落码 (3位)
        step_bin = row(5:8);    % 段内码 (4位)
        
        % 二进制转十进制
        seg = bin2dec(char(seg_bin + '0'));      % 段落号 (0-7)
        step_idx = bin2dec(char(step_bin + '0')); % 量化级别 (0-15)
        
        % === 3. 根据段落号确定解码参数 ===
        % 参数必须与 alaw_compress 保持一致!
        step_size = 0;   % 量化步长
        base_val = 0;    % 段落起始值
        
        if seg == 0
            % 段落0
            step_size = 1/2048;
            base_val = 0;
        elseif seg == 1
            % 段落1: 与段落0斜率相同 (13折线特性)
            step_size = 1/2048;
            base_val = 1/128;
        elseif seg == 2
            % 段落2
            step_size = 1/1024;
            base_val = 1/64;
        elseif seg == 3
            % 段落3
            step_size = 1/512;
            base_val = 1/32;
        elseif seg == 4
            % 段落4
            step_size = 1/256;
            base_val = 1/16;
        elseif seg == 5
            % 段落5
            step_size = 1/128;
            base_val = 1/8;
        elseif seg == 6
            % 段落6
            step_size = 1/64;
            base_val = 1/4;
        else  % seg == 7
            % 段落7
            step_size = 1/32;
            base_val = 1/2;
        end
        
        % === 4. 计算重建值 ===
        % 重建值 = 段起始值 + 量化级×步长 + 步长/2 (取量化区间中心点)
        val = base_val + step_idx * step_size + step_size/2;
        
        % === 5. 恢复符号 ===
        % 符号位: 1=正, 0=负
        if sign_bit == 0
            val = -val;
        end
        
        x_recon(i) = val;
    end
end
