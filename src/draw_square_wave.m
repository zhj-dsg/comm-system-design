function [t_wave, y_wave] = draw_square_wave(symbols, T_symbol, fs)
% DRAW_SQUARE_WAVE 生成方波/阶梯波绘图数据
%
% 功能描述:
%   将符号序列转换为连续的方波波形数据，用于绘制线路编码的时域
%   波形图。每个符号在其周期内保持恒定电平。
%
% 调用格式:
%   [t_wave, y_wave] = draw_square_wave(symbols, T_symbol, fs)
%
% 输入参数:
%   symbols  - 符号电平向量 (1×N)
%              元素为 -1, 0, +1 (或其他电平值)
%              由线路编码函数 (code_ami, code_hdb3 等) 生成
%
%   T_symbol - 符号周期 (秒)
%              每个符号的持续时间
%
%   fs       - 采样频率 (Hz)
%              用于生成波形的采样率
%              越高则波形越平滑
%
% 输出参数:
%   t_wave - 时间向量 (秒)
%            从 0 到 N×T_symbol
%
%   y_wave - 波形幅度向量
%            每个符号周期内为恒定值
%
% 波形生成原理:
%   ┌────────────────────────────────────────────────────────┐
%   │ 对于每个符号:                                          │
%   │   1. 计算该符号在输出数组中的索引范围                  │
%   │   2. 将该范围内的所有采样点设为符号值                  │
%   │                                                        │
%   │ 结果: 阶梯状波形，每个台阶宽度 = T_symbol             │
%   └────────────────────────────────────────────────────────┘
%
% 波形示意:
%    y_wave
%     +1 ─────┐     ┌─────┐           ┌─────
%             │     │     │           │
%      0      └─────┘     └───────────┘
%             
%     -1                       ─────────
%         |-----|-----|-----|-----|-----|
%           sym1  sym2  sym3  sym4  sym5
%
% 使用示例:
%   % 生成 AMI 编码波形
%   bits = [1 0 1 1 0 0 1];
%   symbols = code_ami(bits);
%   [t, y] = draw_square_wave(symbols, 0.001, 10000);
%   
%   % 绘图
%   plot(t*1000, y, 'LineWidth', 2);
%   xlabel('时间 (ms)');
%   ylabel('电平');
%   title('AMI 编码波形');
%   ylim([-1.5, 1.5]);
%   grid on;
%
% 对于双倍速率码 (CMI, BPH):
%   这些码型的符号数是比特数的2倍，每个符号占半个比特周期
%   调用时需要相应调整 T_symbol:
%   
%   T_bit = 0.001;  % 比特周期
%   T_symbol = T_bit / 2;  % 符号周期 (CMI/BPH)
%   symbols = code_cmi(bits);
%   [t, y] = draw_square_wave(symbols, T_symbol, fs);
%
% 相关函数:
%   code_ami, code_hdb3, code_cmi, code_bph - 线路编码函数
%
% 作者: CommSystemDesign 项目组
% 版本: 1.0
% 日期: 2024-12

    N = length(symbols);
    
    % 计算每个符号的采样点数
    samples_per_symbol = round(T_symbol * fs);
    
    % 计算总采样点数
    total_samples = N * samples_per_symbol;
    
    % 生成时间向量
    t_wave = 0:1/fs:(total_samples-1)/fs;
    
    % 预分配波形数组
    y_wave = zeros(1, total_samples);
    
    % 逐符号填充波形
    for i = 1:N
        val = symbols(i);  % 获取当前符号电平
        
        % 计算当前符号在波形数组中的索引范围
        idx_start = (i-1)*samples_per_symbol + 1;
        idx_end = min(i*samples_per_symbol, total_samples);
        
        % 将该范围内所有采样点设为符号电平
        y_wave(idx_start:idx_end) = val;
    end
end
