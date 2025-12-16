function [demod_bits, I_rx, Q_rx] = demod_qpsk(rx_sig, fc, fs, T_symbol)
% DEMOD_QPSK 正交相移键控 (QPSK) 解调
%
% 功能描述:
%   实现 QPSK 信号的相干解调。使用 I/Q 正交解调提取基带信号，
%   然后根据相位判决恢复原始比特。本实现采用 4PSK-A 方式解调。
%
% 调用格式:
%   [demod_bits, I_rx, Q_rx] = demod_qpsk(rx_sig, fc, fs, T_symbol)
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
%   demod_bits - 解调后的比特向量 (1×2N)
%                每个符号输出2比特
%
%   I_rx       - I路接收值向量 (1×N)
%                用于绘制接收星座图
%
%   Q_rx       - Q路接收值向量 (1×N)
%                用于绘制接收星座图
%
% QPSK解调原理:
%   
%   步骤1: I/Q相干解调
%   ┌────────────────────────────────────────────────────────┐
%   │ 接收信号: r(t) = cos(2πfc×t + φ) + n(t)                │
%   │                                                        │
%   │ I路: r(t) × cos(2πfc×t) → 积分 → I值                  │
%   │ Q路: r(t) × (-sin(2πfc×t)) → 积分 → Q值               │
%   │                                                        │
%   │ 低通滤波后 (积分实现):                                 │
%   │   I = cos(φ), Q = sin(φ)                               │
%   └────────────────────────────────────────────────────────┘
%   
%   步骤2: 相位计算与判决
%   ┌────────────────────────────────────────────────────────┐
%   │ 计算相位角: φ = atan2(Q, I)                            │
%   │                                                        │
%   │ 判决区域 (4PSK-A方式):                                 │
%   │   -45° ~ 45°    → 00 (0°)                             │
%   │   45° ~ 135°    → 10 (90°)                            │
%   │   135° ~ -135°  → 11 (180°)                           │
%   │   -135° ~ -45°  → 01 (270°)                           │
%   └────────────────────────────────────────────────────────┘
%
% 判决区域示意图:
%                   Q
%                   │     10
%           11      │   (90°)
%         (180°)    │    /
%            ╲      │   /
%             ╲     │  /
%              ╲    │ /
%   ────────────╲───┼/──────────→ I
%                ╲  /│           00
%                 ╲/ │         (0°)
%                 /╲ │
%                /  ╲│
%           01      │
%         (270°)    │
%                   │
%
% 关键技术点:
%   1. 载波相位同步:
%      使用全局时间向量生成本地 I/Q 载波
%
%   2. 相干检测:
%      r(t)×cos(wt) 和 r(t)×(-sin(wt)) 分别提取 I 和 Q 分量
%
%   3. atan2函数:
%      返回值范围 [-π, π]，需要正确划分判决区域
%
% 使用示例:
%   % 调制
%   bits = [1 0 1 1 0 0 0 1];
%   [sig, t, ~, ~] = mod_qpsk(bits, 1000, 20000, 0.02);
%   
%   % 加噪
%   rx_sig = awgn_channel(sig, 10);
%   
%   % 解调
%   [rx_bits, I_rx, Q_rx] = demod_qpsk(rx_sig, 1000, 20000, 0.02);
%   
%   % 绘制接收星座图
%   scatter(I_rx, Q_rx, 'filled');
%
% 相关函数:
%   mod_qpsk - QPSK调制
%   demod_ook - OOK解调
%   demod_2dpsk - 2DPSK解调
%
% 作者: CommSystemDesign 项目组
% 版本: 1.0
% 日期: 2024-12

    N_samples = length(rx_sig);
    samples_per_symbol = round(T_symbol * fs);
    num_symbols = floor(N_samples / samples_per_symbol);
    
    % 预分配输出数组
    demod_bits = zeros(1, num_symbols * 2);  % 每符号2比特
    I_rx = zeros(1, num_symbols);  % I路值 (用于星座图)
    Q_rx = zeros(1, num_symbols);  % Q路值 (用于星座图)
    
    % === 关键: 生成全局时间向量 ===
    % 使用与调制器相同的时间基准，确保载波相位一致
    t_total = (0:N_samples-1) / fs;
    
    % === 逐符号解调 ===
    for k = 1:num_symbols
        % 确定当前符号的索引范围
        idx_start = (k-1)*samples_per_symbol + 1;
        idx_end = min(idx_start + samples_per_symbol - 1, N_samples);
        
        % 提取当前符号的接收信号段
        segment = rx_sig(idx_start:idx_end);
        t_seg = t_total(idx_start:idx_end);
        len = length(segment);
        
        % === I/Q相干解调 ===
        % 生成与调制器相位一致的本地载波
        c_cos = cos(2*pi*fc*t_seg);      % I路载波
        c_sin = -sin(2*pi*fc*t_seg);     % Q路载波 (注意负号)
        
        % 数学推导:
        % 发送信号: s(t) = cos(2πfc×t + φ) = cos(φ)cos(wt) - sin(φ)sin(wt)
        % 即: s(t) = I×cos(wt) + Q×(-sin(wt))，其中 I=cos(φ), Q=sin(φ)
        %
        % I路解调: s(t)×cos(wt) 积分 ≈ I×T/2
        % Q路解调: s(t)×(-sin(wt)) 积分 ≈ Q×T/2
        
        % 相关积分并归一化
        I_val = sum(segment .* c_cos) * 2 / len;
        Q_val = sum(segment .* c_sin) * 2 / len;
        
        % 保存用于星座图显示
        I_rx(k) = I_val;
        Q_rx(k) = Q_val;
        
        % === 相位计算与判决 ===
        % atan2返回值范围: [-π, π]
        phase = atan2(Q_val, I_val);
        
        % 根据相位判决比特 (4PSK-A方式)
        % 判决边界: ±45°, ±135°
        if phase >= -pi/4 && phase < pi/4
            % -45° ~ 45° → 00 (0°相位)
            b1 = 0; b2 = 0;
        elseif phase >= pi/4 && phase < 3*pi/4
            % 45° ~ 135° → 10 (90°相位)
            b1 = 1; b2 = 0;
        elseif phase >= 3*pi/4 || phase < -3*pi/4
            % 135° ~ -135° → 11 (180°相位)
            b1 = 1; b2 = 1;
        else
            % -135° ~ -45° → 01 (270°相位)
            b1 = 0; b2 = 1;
        end
        
        % 输出解调比特
        demod_bits(2*k-1) = b1;
        demod_bits(2*k) = b2;
    end
end
