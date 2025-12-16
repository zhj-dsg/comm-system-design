function [encoded_bits, quantized_val] = alaw_compress(x)
% ALAW_COMPRESS A律13折线压缩编码
%
% 功能描述:
%   实现 ITU-T G.711 标准的 A律压缩算法。A律压缩是一种非均匀量化
%   方法，具有"压大放小"特性：对小信号放大，对大信号压缩，从而
%   在有限的比特数下提高小信号的信噪比。
%
% 调用格式:
%   [encoded_bits, quantized_val] = alaw_compress(x)
%
% 输入参数:
%   x - 输入信号向量 (归一化到 -1 ~ +1 范围)
%       采样后的模拟信号值，每个元素代表一个采样点
%
% 输出参数:
%   encoded_bits - 8位PCM码矩阵 (N×8)
%                  每行对应一个采样点的编码结果:
%                  - 第1位: 符号位 (1=正, 0=负)
%                  - 第2-4位: 段落码 (表示8个段落之一)
%                  - 第5-8位: 段内码 (表示段内16个量化级之一)
%
%   quantized_val - 量化后的信号值向量 (N×1)
%                   经过量化后的近似值，用于计算量化误差
%
% A律压缩特性:
%   A律压缩函数 (A = 87.6):
%   
%   对于 |x| < 1/A:
%       y = (A × |x|) / (1 + ln(A))
%   
%   对于 |x| >= 1/A:
%       y = (1 + ln(A × |x|)) / (1 + ln(A))
%
% 13折线近似:
%   将 A律压缩曲线近似为13段折线 (实际为8段，但前两段斜率相同)
%   
%   段落号 |  输入范围        |  量化步长  |  起始值
%   -------|------------------|-----------|----------
%     0    |  0 ~ 1/128       |  1/2048   |   0
%     1    |  1/128 ~ 1/64    |  1/2048   |  1/128
%     2    |  1/64 ~ 1/32     |  1/1024   |  1/64
%     3    |  1/32 ~ 1/16     |  1/512    |  1/32
%     4    |  1/16 ~ 1/8      |  1/256    |  1/16
%     5    |  1/8 ~ 1/4       |  1/128    |  1/8
%     6    |  1/4 ~ 1/2       |  1/64     |  1/4
%     7    |  1/2 ~ 1         |  1/32     |  1/2
%   
%   注意: 段落0和段落1的斜率相同 (都是1/2048)，形成"13折线"
%
% 8位PCM码格式:
%   ┌───┬───┬───┬───┬───┬───┬───┬───┐
%   │ S │S1 │S2 │S3 │Q1 │Q2 │Q3 │Q4 │
%   └───┴───┴───┴───┴───┴───┴───┴───┘
%     ↑   └────┬────┘ └─────┬─────┘
%   符号位   段落码(0-7)   段内码(0-15)
%
% 使用示例:
%   % 对采样信号进行A律编码
%   x = [0.1, -0.5, 0.8, -0.02];
%   [code, qval] = alaw_compress(x);
%   disp('编码结果:');
%   disp(code);
%
% 相关函数:
%   alaw_expand - A律扩张解码 (与本函数互逆)
%
% 参考标准:
%   ITU-T G.711 - PCM of Voice Frequencies
%
% 作者: CommSystemDesign 项目组
% 版本: 1.0
% 日期: 2024-12

    % A律参数 (ITU-T G.711 标准值)
    A = 87.6;
    
    % 获取输入信号长度并预分配输出数组
    len = length(x);
    encoded_bits = zeros(len, 8);   % 每个采样点8位编码
    quantized_val = zeros(len, 1);  % 量化后的值
    
    % 逐个采样点进行编码
    for i = 1:len
        val = x(i);
        
        % === 1. 符号位处理 ===
        % 取绝对值并记录符号
        % 符号位: 1 = 正数/零, 0 = 负数
        if val >= 0
            sign_bit = 1;
        else
            sign_bit = 0;
            val = -val;  % 取绝对值进行后续处理
        end
        
        % === 2. 幅度限制 ===
        % 防止过载，将幅度限制在 [0, 1] 范围内
        if val > 1
            val = 1;
        end
        
        % === 3. 段落判定 (13折线) ===
        % 根据信号幅度确定所属段落、量化步长和段落起始值
        % 
        % 13折线特性：
        % - 8个段落，每段16个量化级
        % - 段落0和段落1斜率相同 (1/2048)
        % - 从段落2开始，每段步长加倍
        
        seg = 0;         % 段落号 (0-7)
        step_size = 0;   % 量化步长
        base_val = 0;    % 段落起始值
        
        if val < 1/128
            % 段落0: 最小信号范围
            seg = 0;
            step_size = 1/2048;
            base_val = 0;
        elseif val < 1/64
            % 段落1: 与段落0斜率相同 (13折线特性)
            seg = 1;
            step_size = 1/2048;
            base_val = 1/128;
        elseif val < 1/32
            % 段落2
            seg = 2;
            step_size = 1/1024;
            base_val = 1/64;
        elseif val < 1/16
            % 段落3
            seg = 3;
            step_size = 1/512;
            base_val = 1/32;
        elseif val < 1/8
            % 段落4
            seg = 4;
            step_size = 1/256;
            base_val = 1/16;
        elseif val < 1/4
            % 段落5
            seg = 5;
            step_size = 1/128;
            base_val = 1/8;
        elseif val < 1/2
            % 段落6
            seg = 6;
            step_size = 1/64;
            base_val = 1/4;
        else
            % 段落7: 最大信号范围
            seg = 7;
            step_size = 1/32;
            base_val = 1/2;
        end
        
        % === 4. 段内量化 ===
        % 计算信号在段内的量化级别 (0-15)
        step_idx = floor((val - base_val) / step_size);
        if step_idx > 15
            step_idx = 15;  % 限制在15以内
        end
        
        % === 5. 计算量化后的重建值 ===
        % 重建值 = 段起始值 + 量化级×步长 + 步长/2 (取量化区间中心)
        quantized_val(i) = base_val + step_idx * step_size + step_size/2;
        if sign_bit == 0
            quantized_val(i) = -quantized_val(i);  % 恢复符号
        end
        
        % === 6. 生成8位PCM码 ===
        % 段落码: 3位二进制表示段落号 (0-7)
        seg_bin = dec2bin(seg, 3) - '0';
        
        % 段内码: 4位二进制表示量化级 (0-15)
        step_bin = dec2bin(step_idx, 4) - '0';
        
        % 组合成8位PCM码: [符号位, 段落码(3位), 段内码(4位)]
        encoded_bits(i, :) = [sign_bit, seg_bin, step_bin];
    end
    
    % 输出说明:
    % encoded_bits 为 N×8 矩阵，每行对应一个采样点的8位PCM码
    % 调用者可根据需要将其展平为串行比特流:
    % serial_bits = reshape(encoded_bits', 1, []);
end
