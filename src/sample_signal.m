function [ts, xs] = sample_signal(t, x, fs_sample)
% SAMPLE_SIGNAL 对模拟信号进行采样
%
% 功能描述:
%   将高采样率的"模拟"信号降采样到指定的采样频率。该函数用于演示
%   奈奎斯特采样定理：当采样频率 fs >= 2*f_max 时，信号可以完美重建；
%   否则会产生混叠失真。
%
% 调用格式:
%   [ts, xs] = sample_signal(t, x, fs_sample)
%
% 输入参数:
%   t         - 原始时间向量 (秒)
%               由 gen_analog_signal 生成的高密度时间向量
%
%   x         - 原始信号幅度向量
%               对应时间向量 t 的信号采样值
%
%   fs_sample - 目标采样频率 (Hz)
%               期望的采样率，用于模拟实际 ADC 采样
%               典型值: 200~8000 Hz (语音通信常用 8000 Hz)
%
% 输出参数:
%   ts - 采样后的时间向量 (秒)
%        包含被采样点对应的时刻
%
%   xs - 采样后的信号幅度向量
%        在采样时刻的信号值
%
% 奈奎斯特采样定理:
%   - 若 fs_sample >= 2 * f_signal: 无混叠，信号可重建
%   - 若 fs_sample < 2 * f_signal:  产生混叠，信号失真
%
%   例如：对于 100Hz 的信号:
%   - fs_sample = 300 Hz: 过采样，信号完好
%   - fs_sample = 200 Hz: 临界采样 (奈奎斯特极限)
%   - fs_sample = 150 Hz: 欠采样，产生混叠
%
% 使用示例:
%   % 生成 100Hz 正弦波并以 300Hz 采样
%   [t, x] = gen_analog_signal(100, 0.8, 0.1, 10000);
%   [ts, xs] = sample_signal(t, x, 300);
%   
%   % 绘图对比
%   plot(t, x, 'b-'); hold on;
%   stem(ts, xs, 'r', 'filled');
%   legend('原始信号', '采样点');
%
% 实现原理:
%   1. 计算原始信号的时间步长 dt
%   2. 计算降采样的步进数 step = (1/fs_sample) / dt
%   3. 以 step 为间隔提取采样点
%
% 相关函数:
%   gen_analog_signal - 生成模拟信号
%
% 作者: CommSystemDesign 项目组
% 版本: 1.0
% 日期: 2024-12

    % 计算原始信号的时间步长 (仿真分辨率)
    dt = t(2) - t(1);
    
    % 计算降采样的步进数
    % step = 每个采样间隔对应多少个原始采样点
    step = round((1/fs_sample) / dt);
    
    % 以 step 为间隔提取采样点的索引
    indices = 1:step:length(t);
    
    % 提取对应的时间和信号值
    ts = t(indices);
    xs = x(indices);
end
