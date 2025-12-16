function [demod_bits] = demod_2dpsk(rx_sig, fc, fs, T_symbol)
% DEMOD_2DPSK 二进制差分相移键控 (2DPSK) 解调
%
% 功能描述:
%   实现 2DPSK 信号的相干解调。先用相干检测恢复 BPSK 比特序列，
%   再进行差分解码还原原始数据。
%
% 调用格式:
%   demod_bits = demod_2dpsk(rx_sig, fc, fs, T_symbol)
%
% 输入参数:
%   rx_sig   - 接收信号向量 (可能含有噪声)
%
%   fc       - 载波频率 (Hz)
%
%   fs       - 采样频率 (Hz)
%
%   T_symbol - 符号周期 (秒)
%
% 输出参数:
%   demod_bits - 解调后的比特向量 (1×N)
%
% 2DPSK解调原理:
%   
%   步骤1: 相干BPSK解调
%   ┌────────────────────────────────────────────┐
%   │ 1. 接收信号与本地载波相乘                  │
%   │ 2. 积分 (匹配滤波)                         │
%   │ 3. 判决:                                   │
%   │    积分 < 0 → b[k] = 1 (180°相位)         │
%   │    积分 ≥ 0 → b[k] = 0 (0°相位)           │
%   └────────────────────────────────────────────┘
%   
%   步骤2: 差分解码
%   ┌────────────────────────────────────────────┐
%   │ a[k] = b[k] ⊕ b[k-1]                       │
%   │                                            │
%   │ 其中:                                      │
%   │   b[k] = BPSK解调得到的比特                │
%   │   a[k] = 差分解码后的原始比特              │
%   │   b[0] = 0 (参考比特)                      │
%   └────────────────────────────────────────────┘
%
% 差分解码示例:
%   BPSK解调 b[k]: 1  1  0  1  1  1  0
%   参考 b[0]:     0
%   解码 a[k]:     1  0  1  1  0  0  1
%                  ↑  ↑  ↑  ↑  ↑  ↑  ↑
%                0⊕1 1⊕1 1⊕0 0⊕1 1⊕1 1⊕1 1⊕0
%
% 关键技术点:
%   1. 载波相位同步:
%      使用全局时间向量生成本地载波，确保与调制器相位一致
%
%   2. 差分编解码的抗相位模糊特性:
%      即使本地载波相位反转180°，差分解码后的结果仍然正确
%      因为异或运算会抵消相位偏移的影响
%
% 使用示例:
%   % 调制
%   bits = [1 0 1 1 0 1];
%   [sig, t] = mod_2dpsk(bits, 1000, 20000, 0.01);
%   
%   % 加噪
%   rx_sig = awgn_channel(sig, 10);
%   
%   % 解调
%   rx_bits = demod_2dpsk(rx_sig, 1000, 20000, 0.01);
%
% 相关函数:
%   mod_2dpsk - 2DPSK调制
%   demod_ook - OOK解调
%   demod_qpsk - QPSK解调
%
% 作者: CommSystemDesign 项目组
% 版本: 1.0
% 日期: 2024-12

    N_samples = length(rx_sig);
    samples_per_symbol = round(T_symbol * fs);
    N_bits = floor(N_samples / samples_per_symbol);
    
    % === 关键: 生成全局时间向量 ===
    % 使用与调制器相同的时间基准，确保载波相位一致
    t_total = (0:N_samples-1) / fs;
    
    % === 步骤1: 相干BPSK解调 ===
    bpsk_bits = zeros(1, N_bits);
    
    for i = 1:N_bits
        idx_start = (i-1)*samples_per_symbol + 1;
        idx_end = min(idx_start + samples_per_symbol - 1, N_samples);
        
        % 提取当前符号的接收信号段
        segment = rx_sig(idx_start:idx_end);
        
        % 获取对应的时间向量
        t_seg = t_total(idx_start:idx_end);
        
        % 生成与调制器相位一致的本地载波
        carrier = cos(2*pi*fc*t_seg);
        
        % 相乘并积分 (匹配滤波)
        corr = sum(segment .* carrier);
        
        % 判决
        % 发送 0° 相位时积分为正，发送 180° 相位时积分为负
        if corr < 0
            bpsk_bits(i) = 1;  % 180° 相位
        else
            bpsk_bits(i) = 0;  % 0° 相位
        end
    end
    
    % === 步骤2: 差分解码 ===
    % a[k] = b[k] ⊕ b[k-1]
    demod_bits = zeros(1, N_bits);
    last_bit = 0;  % 参考比特
    
    for i = 1:N_bits
        demod_bits(i) = xor(bpsk_bits(i), last_bit);
        last_bit = bpsk_bits(i);  % 更新参考为当前BPSK比特
    end
end
