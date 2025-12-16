function [mod_sig, t] = mod_2dpsk(bits, fc, fs, T_symbol)
% MOD_2DPSK 二进制差分相移键控 (2DPSK) 调制
%
% 功能描述:
%   实现 2DPSK (Differential Phase Shift Keying) 调制。该调制方式
%   先对输入比特进行差分编码，再进行 BPSK 调制。差分编码可以解决
%   相干解调中的相位模糊问题。
%
% 调用格式:
%   [mod_sig, t] = mod_2dpsk(bits, fc, fs, T_symbol)
%
% 输入参数:
%   bits     - 二进制比特向量 (1×N)
%              元素为 0 或 1
%
%   fc       - 载波频率 (Hz)
%              应设为比特率的整数倍
%
%   fs       - 采样频率 (Hz)
%              仿真采样率 (建议 fs >= 10×fc)
%
%   T_symbol - 符号周期 (秒)
%              每个比特的持续时间
%
% 输出参数:
%   mod_sig - 调制后的信号向量 (1×M)
%
%   t       - 时间向量 (秒) (1×M)
%
% 2DPSK调制原理:
%   
%   步骤1: 差分编码
%   ┌────────────────────────────────────────────┐
%   │ b[k] = a[k] ⊕ b[k-1]                       │
%   │                                            │
%   │ 其中:                                      │
%   │   a[k] = 输入比特                          │
%   │   b[k] = 差分编码后的比特                  │
%   │   b[0] = 0 (参考比特)                      │
%   │   ⊕ = 异或运算                             │
%   └────────────────────────────────────────────┘
%   
%   步骤2: BPSK调制
%   ┌────────────────────────────────────────────┐
%   │ b[k] = 0 → s(t) = cos(2πfc×t)     (0°)    │
%   │ b[k] = 1 → s(t) = cos(2πfc×t + π) (-cos)  │
%   └────────────────────────────────────────────┘
%
% 差分编码示例:
%   输入 a[k]:    1  0  1  1  0  0  1
%   参考 b[0]:    0
%   编码 b[k]:    1  1  0  1  1  1  0
%                 ↑  ↑  ↑  ↑  ↑  ↑  ↑
%               0⊕1 1⊕0 1⊕1 0⊕1 1⊕0 1⊕0 1⊕1
%
% 2DPSK特性:
%   优点:
%   - 解决相位模糊问题 (接收端不需要知道绝对相位)
%   - 可使用简单的差分检测
%   - 抗相位跳变能力强
%
%   缺点:
%   - 误码扩散 (一个符号错误会影响两个比特)
%   - 性能比相干BPSK略差 (约3dB)
%
% 应用场景:
%   - 无线通信
%   - 卫星通信
%   - 需要简化接收机的场合
%
% 使用示例:
%   bits = [1 0 1 1 0 1];
%   [sig, t] = mod_2dpsk(bits, 1000, 20000, 0.01);
%   plot(t, sig);
%
% 相关函数:
%   demod_2dpsk - 2DPSK解调
%   mod_ook - OOK调制
%   mod_qpsk - QPSK调制
%
% 作者: CommSystemDesign 项目组
% 版本: 1.0
% 日期: 2024-12

    N = length(bits);
    
    % === 步骤1: 差分编码 ===
    % b[k] = a[k] ⊕ b[k-1]
    diff_bits = zeros(1, N);
    last_bit = 0;  % 参考比特 b[0] = 0
    
    for i = 1:N
        % 异或运算: 当前输入 XOR 上一个编码输出
        diff_bits(i) = xor(bits(i), last_bit);
        last_bit = diff_bits(i);  % 更新参考
    end
    
    % === 步骤2: BPSK调制 ===
    % 生成时间向量
    t_total = N * T_symbol;
    t = 0:1/fs:t_total-1/fs;
    
    % 预分配调制信号数组
    mod_sig = zeros(1, length(t));
    samples_per_symbol = round(T_symbol * fs);
    
    % 逐符号调制
    for i = 1:N
        idx_start = (i-1)*samples_per_symbol + 1;
        idx_end = min(i*samples_per_symbol, length(t));
        t_sym = t(idx_start:idx_end);
        
        if diff_bits(i) == 1
            % 差分编码 '1' → 180° 相位 (反相载波)
            mod_sig(idx_start:idx_end) = cos(2*pi*fc*t_sym + pi);
        else
            % 差分编码 '0' → 0° 相位 (同相载波)
            mod_sig(idx_start:idx_end) = cos(2*pi*fc*t_sym);
        end
    end
end
