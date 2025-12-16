function [mod_sig, t] = mod_ook(bits, fc, fs, T_symbol)
% MOD_OOK 开关键控 (OOK) 调制
%
% 功能描述:
%   实现 OOK (On-Off Keying) 调制，也称为二进制振幅键控 (2ASK)。
%   这是最简单的数字调制方式：发送 '1' 时输出载波，发送 '0' 时
%   输出零信号。
%
% 调用格式:
%   [mod_sig, t] = mod_ook(bits, fc, fs, T_symbol)
%
% 输入参数:
%   bits     - 二进制比特向量 (1×N)
%              元素为 0 或 1
%
%   fc       - 载波频率 (Hz)
%              应设为比特率的整数倍以保证完整载波周期
%              推荐: fc = bit_rate × 4
%
%   fs       - 采样频率 (Hz)
%              仿真采样率，应远大于载波频率 (建议 fs >= 10×fc)
%
%   T_symbol - 符号周期 (秒)
%              每个比特的持续时间，bit_rate = 1/T_symbol
%
% 输出参数:
%   mod_sig - 调制后的信号向量 (1×M)
%             M = N × T_symbol × fs
%
%   t       - 时间向量 (秒) (1×M)
%             对应 mod_sig 的时间轴
%
% OOK调制公式:
%   s(t) = A × m(t) × cos(2πfc×t)
%   
%   其中:
%   - A = 1 (归一化幅度)
%   - m(t) = 1 当发送 '1'
%   - m(t) = 0 当发送 '0'
%
% 波形示意:
%   输入:    1    0    1    1    0
%          ┌───┐     ┌───┐┌───┐
%   输出:  ~~~~~     ~~~~~~~~     (~ 表示正弦波)
%          └───┘     └───┘└───┘
%
% OOK调制特性:
%   优点:
%   - 实现简单，成本低
%   - 解调器结构简单 (包络检测即可)
%
%   缺点:
%   - 抗噪声能力差 (平均功率只有峰值的一半)
%   - 频谱效率低
%   - 发送 '0' 时完全没有能量，时钟恢复困难
%
% 应用场景:
%   - 光纤通信
%   - RFID系统
%   - 遥控器
%
% 使用示例:
%   bits = [1 0 1 1 0 1];
%   fc = 1000;      % 1 kHz 载波
%   fs = 20000;     % 20 kHz 采样
%   T_symbol = 0.01; % 10 ms 符号周期
%   [sig, t] = mod_ook(bits, fc, fs, T_symbol);
%   plot(t, sig);
%   xlabel('时间 (s)'); ylabel('幅度');
%
% 相关函数:
%   demod_ook - OOK解调
%   mod_2dpsk - 2DPSK调制
%   mod_qpsk  - QPSK调制
%
% 作者: CommSystemDesign 项目组
% 版本: 1.0
% 日期: 2024-12

    N = length(bits);
    
    % 计算总时长和时间向量
    t_total = N * T_symbol;
    t = 0:1/fs:t_total-1/fs;
    
    % 预分配调制信号数组
    mod_sig = zeros(1, length(t));
    
    % 每个符号的采样点数
    samples_per_symbol = round(T_symbol * fs);
    
    % === 逐符号调制 ===
    for i = 1:N
        % 计算当前符号在信号数组中的索引范围
        idx_start = (i-1)*samples_per_symbol + 1;
        idx_end = min(i*samples_per_symbol, length(t));
        
        % 获取当前符号时间段的时间向量 (用于生成载波)
        t_sym = t(idx_start:idx_end);
        
        if bits(i) == 1
            % 发送 '1': 输出载波 cos(2πfc×t)
            mod_sig(idx_start:idx_end) = cos(2*pi*fc*t_sym);
        else
            % 发送 '0': 输出零信号
            mod_sig(idx_start:idx_end) = 0;
        end
    end
end
