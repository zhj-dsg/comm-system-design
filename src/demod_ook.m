function [demod_bits] = demod_ook(rx_sig, fc, fs, T_symbol)
% DEMOD_OOK 开关键控 (OOK) 解调
%
% 功能描述:
%   实现 OOK 信号的相干解调。使用匹配滤波器原理，将接收信号与
%   本地载波相乘后积分，根据积分结果判决比特值。
%
% 调用格式:
%   demod_bits = demod_ook(rx_sig, fc, fs, T_symbol)
%
% 输入参数:
%   rx_sig   - 接收信号向量 (可能含有噪声)
%
%   fc       - 载波频率 (Hz)
%              必须与调制端相同
%
%   fs       - 采样频率 (Hz)
%              必须与调制端相同
%
%   T_symbol - 符号周期 (秒)
%              必须与调制端相同
%
% 输出参数:
%   demod_bits - 解调后的比特向量 (1×N)
%                元素为 0 或 1
%
% 解调原理 (相干检测 + 匹配滤波):
%   1. 将接收信号与本地载波相乘:
%      r(t) × cos(2πfc×t)
%   
%   2. 积分 (匹配滤波):
%      若发送 '1': 积分结果 ≈ T/2 (正值)
%      若发送 '0': 积分结果 ≈ 0
%   
%   3. 阈值判决:
%      积分结果 > 阈值 → 判为 '1'
%      积分结果 ≤ 阈值 → 判为 '0'
%
% 数学推导:
%   发送 '1' 时: s(t) = cos(2πfc×t)
%   接收信号: r(t) = s(t) + n(t)
%   相乘: r(t)×cos(2πfc×t) = cos²(2πfc×t) + n(t)×cos(2πfc×t)
%                          = 0.5 + 0.5×cos(4πfc×t) + 噪声
%   积分后: 约等于 0.5×T = T/2 (高频分量积分为零)
%
% 关键技术点:
%   1. 载波相位同步:
%      解调器使用全局时间 t_total 生成本地载波，确保与调制器
%      载波相位完全一致。这是相干检测的关键。
%
%   2. 阈值选择:
%      阈值设为理想相关输出的一半 (0.5 × T/2 = T/4)
%      这在 '0' 和 '1' 的输出之间提供最大判决余量
%
% 使用示例:
%   % 调制
%   bits = [1 0 1 1 0 1];
%   [sig, t] = mod_ook(bits, 1000, 20000, 0.01);
%   
%   % 加噪
%   rx_sig = awgn_channel(sig, 10);  % 10 dB SNR
%   
%   % 解调
%   rx_bits = demod_ook(rx_sig, 1000, 20000, 0.01);
%   
%   % 计算误码率
%   ber = sum(bits ~= rx_bits) / length(bits);
%
% 相关函数:
%   mod_ook - OOK调制
%   demod_2dpsk - 2DPSK解调
%   demod_qpsk - QPSK解调
%
% 作者: CommSystemDesign 项目组
% 版本: 1.0
% 日期: 2024-12

    N_samples = length(rx_sig);
    samples_per_symbol = round(T_symbol * fs);
    N_bits = floor(N_samples / samples_per_symbol);
    
    % 预分配输出数组
    demod_bits = zeros(1, N_bits);
    
    % === 关键: 生成全局时间向量 ===
    % 使用与调制器相同的时间基准，确保载波相位一致
    t_total = (0:N_samples-1) / fs;
    
    % === 计算判决阈值 ===
    % 理想情况下发送 '1' 时的相关输出:
    % ∫cos²(wt)dt ≈ T/2
    ideal_corr_one = samples_per_symbol / 2;
    
    % 阈值设为理想值的一半，使判决点在 '0' 和 '1' 输出的中间
    threshold = ideal_corr_one * 0.5;
    
    % === 逐符号解调 ===
    for i = 1:N_bits
        % 确定当前符号的索引范围
        idx_start = (i-1)*samples_per_symbol + 1;
        idx_end = min(idx_start + samples_per_symbol - 1, N_samples);
        
        % 提取当前符号的接收信号段
        segment = rx_sig(idx_start:idx_end);
        
        % 获取对应的时间向量 (用于生成本地载波)
        t_seg = t_total(idx_start:idx_end);
        
        % === 相干检测 ===
        % 生成与调制器相位一致的本地载波
        carrier = cos(2*pi*fc*t_seg);
        
        % 相乘并积分 (匹配滤波)
        corr = sum(segment .* carrier);
        
        % === 阈值判决 ===
        if corr > threshold
            demod_bits(i) = 1;
        else
            demod_bits(i) = 0;
        end
    end
end
