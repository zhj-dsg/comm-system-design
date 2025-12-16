function [mod_sig, t, I_sym, Q_sym] = mod_qpsk(bits, fc, fs, T_symbol)
% MOD_QPSK 正交相移键控 (QPSK) 调制
%
% 功能描述:
%   实现 QPSK (Quadrature Phase Shift Keying) 调制，也称为 4PSK。
%   每个符号携带2个比特信息，通过4种不同的载波相位来表示。
%   本实现采用 4PSK-A 方式和格雷码映射。
%
% 调用格式:
%   [mod_sig, t, I_sym, Q_sym] = mod_qpsk(bits, fc, fs, T_symbol)
%
% 输入参数:
%   bits     - 二进制比特向量 (1×N)
%              长度应为偶数，否则自动补0
%
%   fc       - 载波频率 (Hz)
%              应设为符号率的整数倍
%
%   fs       - 采样频率 (Hz)
%              仿真采样率 (建议 fs >= 10×fc)
%
%   T_symbol - 符号周期 (秒)
%              每个QPSK符号 (2比特) 的持续时间
%              注意: 符号周期 = 2 × 比特周期
%
% 输出参数:
%   mod_sig - 调制后的信号向量 (1×M)
%
%   t       - 时间向量 (秒) (1×M)
%
%   I_sym   - I路符号值向量 (1×N/2)
%             用于绘制星座图
%
%   Q_sym   - Q路符号值向量 (1×N/2)
%             用于绘制星座图
%
% QPSK调制原理 (4PSK-A方式):
%   
%   相位映射表 (格雷码):
%   ┌────────┬────────┬─────────┬────────────────────┐
%   │ 双比特 │  相位  │  I/Q值  │      波形表达式    │
%   ├────────┼────────┼─────────┼────────────────────┤
%   │   00   │   0°   │ (+1, 0) │ cos(2πfc×t)        │
%   │   01   │  270°  │ (0, -1) │ cos(2πfc×t + 3π/2) │
%   │   10   │   90°  │ (0, +1) │ cos(2πfc×t + π/2)  │
%   │   11   │  180°  │ (-1, 0) │ cos(2πfc×t + π)    │
%   └────────┴────────┴─────────┴────────────────────┘
%
%   格雷码特性: 相邻符号仅差1比特，降低误码扩散
%
% 星座图:
%              Q
%              │
%         10   │   
%         (90°)●
%              │
%    ──────────┼──────────→ I
%     11       │       00
%    (180°)●   │       ●(0°)
%              │
%              ●
%         01(270°)
%              │
%
% 调制信号表达式:
%   s(t) = cos(2πfc×t + φ)
%   其中 φ 为相位映射表中对应的相位值
%
% QPSK特性:
%   优点:
%   - 频谱效率是BPSK的2倍 (每符号2比特)
%   - 格雷码映射降低相邻符号错误影响
%   - 功率效率高
%
%   缺点:
%   - 解调器复杂度增加
%   - 对相位噪声敏感
%
% 应用场景:
%   - 数字电视 (DVB-S)
%   - 无线局域网 (WLAN)
%   - 移动通信 (LTE)
%   - 卫星通信
%
% 使用示例:
%   bits = [1 0 1 1 0 0 0 1];
%   [sig, t, I, Q] = mod_qpsk(bits, 1000, 20000, 0.02);
%   
%   % 绘制调制信号
%   subplot(2,1,1); plot(t, sig);
%   title('QPSK调制信号');
%   
%   % 绘制星座图
%   subplot(2,1,2); scatter(I, Q, 'filled');
%   title('QPSK星座图');
%
% 相关函数:
%   demod_qpsk - QPSK解调
%   mod_ook - OOK调制
%   mod_2dpsk - 2DPSK调制
%
% 作者: CommSystemDesign 项目组
% 版本: 1.0
% 日期: 2024-12

    N = length(bits);
    
    % === 比特数检查 ===
    % QPSK每符号需要2比特，确保比特数为偶数
    if mod(N, 2) ~= 0
        bits = [bits, 0];  % 补0
        N = N + 1;
    end
    
    % 计算符号数
    num_symbols = N / 2;
    
    % === 生成时间向量 ===
    t_total = num_symbols * T_symbol;
    t = 0:1/fs:t_total-1/fs;
    samples_per_symbol = round(T_symbol * fs);
    
    % 预分配数组
    mod_sig = zeros(1, length(t));
    I_sym = zeros(1, num_symbols);  % I路符号值 (用于星座图)
    Q_sym = zeros(1, num_symbols);  % Q路符号值 (用于星座图)
    
    % === 相位映射表 (4PSK-A方式，格雷码) ===
    % 索引: symbol_val + 1 (MATLAB从1开始)
    % symbol_val = b1*2 + b2
    %   00 → 0, 01 → 1, 10 → 2, 11 → 3
    %
    % 相位:
    %   00 (0) → 0°
    %   01 (1) → 270° = 3π/2
    %   10 (2) → 90° = π/2
    %   11 (3) → 180° = π
    phase_map = [0, 3*pi/2, pi/2, pi];
    
    % === 逐符号调制 ===
    for k = 1:num_symbols
        % 提取双比特
        b1 = bits(2*k-1);  % 第一个比特 (高位)
        b2 = bits(2*k);    % 第二个比特 (低位)
        
        % 组合成符号值 (0-3)
        symbol_val = b1 * 2 + b2;
        
        % 查表获取相位
        phase = phase_map(symbol_val + 1);
        
        % === 计算星座点坐标 ===
        % 使用 cos(wt + phi) 调制
        % 对应 I = cos(phi), Q = sin(phi)
        % 缩放因子0.7用于显示美观
        I_sym(k) = 0.7 * cos(phase);
        Q_sym(k) = 0.7 * sin(phase);
        
        % === 生成调制信号 ===
        % 确定当前符号在信号数组中的索引范围
        idx_start = (k-1)*samples_per_symbol + 1;
        idx_end = min(k*samples_per_symbol, length(t));
        
        % 使用全局时间 t，保持载波相位连续
        t_sym = t(idx_start:idx_end);
        
        % s(t) = cos(2πfc×t + φ)
        mod_sig(idx_start:idx_end) = cos(2*pi*fc*t_sym + phase);
    end
end
