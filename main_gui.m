function main_gui
% MAIN_GUI 数字通信系统仿真平台 - 主程序入口
%
% 功能描述:
%   本程序是一个基于 MATLAB GUI 的数字通信系统仿真平台，提供
%   交互式界面用于演示和仿真数字通信系统的各个环节。
%
% 主要功能模块:
%   1. 模块独立演示:
%      - 模拟信号采样 (奈奎斯特定理演示)
%      - A律PCM编码 (13折线压缩)
%      - 线路编码 (AMI, HDB3, CMI, BPH)
%      - 数字调制 (OOK, 2DPSK, QPSK)
%
%   2. 全系统组合仿真:
%      - 完整通信链路: 信源→采样→PCM编码→调制/编码→信道→解调/解码→PCM解码→重建
%      - 5节点波形显示
%      - 误码率 (BER) 计算
%      - BER-SNR 曲线绘制
%
% 系统流程图:
%   ┌─────────┐   ┌─────────┐   ┌─────────┐   ┌─────────┐   ┌─────────┐
%   │ 模拟信源 │→│  采样   │→│ A律PCM  │→│ 调制/   │→│  信道   │
%   │ (正弦波) │   │         │   │  编码   │   │ 线路编码│   │ (AWGN)  │
%   └─────────┘   └─────────┘   └─────────┘   └─────────┘   └─────────┘
%                                                                  │
%   ┌─────────┐   ┌─────────┐   ┌─────────┐   ┌─────────┐         │
%   │ 信号重建 │←│ A律PCM  │←│ 解调/   │←│ 接收信号 │←────────┘
%   │  (输出) │   │  解码   │   │ 线路解码│   │         │
%   └─────────┘   └─────────┘   └─────────┘   └─────────┘
%
% 使用方法:
%   在 MATLAB 命令窗口中输入: main_gui
%
% 界面操作:
%   - 选项卡1 "模块独立演示": 选择模块、设置参数、点击"运行演示"
%   - 选项卡2 "全系统组合仿真": 设置参数、点击"开始仿真"或"BER-SNR曲线"
%
% 依赖文件:
%   src/ 目录下的所有 .m 文件
%
% 参考资料:
%   - ITU-T G.711 (A律PCM)
%   - 《通信原理》樊昌信
%
% 作者: CommSystemDesign 项目组
% 版本: 1.2
% 日期: 2024-12
% 更新历史:
%   v1.0 - 初始版本
%   v1.1 - 修复BER计算问题，优化载波相位同步
%   v1.2 - 完善文档注释，扩展SNR范围

    % 添加 src 目录到 MATLAB 路径
    addpath('src');
    
    % 创建主窗口
    hFig = figure('Name', '数字通信系统仿真平台', ...
                  'NumberTitle', 'off', ...
                  'Position', [100, 100, 1200, 800], ...
                  'MenuBar', 'none', ...
                  'ToolBar', 'figure');
    
    % 创建选项卡组
    hTabGroup = uitabgroup(hFig, 'Position', [0, 0, 1, 1]);
    
    % === 选项卡 1: 模块独立演示 ===
    hTabIndep = uitab(hTabGroup, 'Title', '模块独立演示');
    create_indep_tab(hTabIndep);
    
    % === 选项卡 2: 全系统组合仿真 ===
    hTabFull = uitab(hTabGroup, 'Title', '全系统组合仿真');
    create_full_tab(hTabFull);
    
    % === 布局辅助函===
    
    function create_indep_tab(parent)
        % 独立模块演示布局
        
        % 控制面板
        hPanelCtrl = uipanel(parent, 'Title', '控制面板', 'Position', [0.01, 0.8, 0.98, 0.19]);
        
        % 模块选择
        uicontrol(hPanelCtrl, 'Style', 'text', 'String', '选择功能模块:', ...
                  'Position', [20, 100, 100, 20], 'HorizontalAlignment', 'left');
        hPopupMod = uicontrol(hPanelCtrl, 'Style', 'popupmenu', ...
                              'String', {'模拟信号采样', 'A律PCM编码', '线路编码(HDB3等)', '数字调制(QPSK等)'}, ...
                              'Position', [130, 100, 150, 20], ...
                              'Callback', @update_indep_params);
        
        % 动态参数区 (占位符，由回调更新)
        hPanelParams = uipanel(hPanelCtrl, 'Title', '参))', 'Position', [0.25, 0.05, 0.6, 0.9]);
        
        % 运行按钮
        uicontrol(hPanelCtrl, 'Style', 'pushbutton', 'String', '运行演示', ...
                  'Position', [1050, 50, 100, 50], ...
                  'FontSize', 12, 'FontWeight', 'bold', ...
                  'Callback', @run_indep_module);
                  
        % 绘图区
        hPanelPlots = uipanel(parent, 'Title', '波形显示', 'Position', [0.01, 0.01, 0.98, 0.78]);
        
        % 存储句柄
        setappdata(parent, 'hPopupMod', hPopupMod);
        setappdata(parent, 'hPanelParams', hPanelParams);
        setappdata(parent, 'hPanelPlots', hPanelPlots);
        
        % 初始化参数
        update_indep_params(hPopupMod, []);
    end

    function update_indep_params(src, ~)
        val = src.Value;
        hPanelParams = getappdata(src.Parent.Parent, 'hPanelParams');
        delete(hPanelParams.Children); % 清除现有控件
        
        switch val
            case 1 % 模拟信号采样
                uicontrol(hPanelParams, 'Style', 'text', 'String', '信号频率 (Hz):', 'Position', [10, 80, 100, 20]);
                uicontrol(hPanelParams, 'Style', 'edit', 'String', '100', 'Tag', 'edit_f_sig', 'Position', [110, 80, 60, 20]);
                
                uicontrol(hPanelParams, 'Style', 'text', 'String', '采样频率 (Hz):', 'Position', [180, 80, 100, 20]);
                uicontrol(hPanelParams, 'Style', 'edit', 'String', '300', 'Tag', 'edit_f_sample', 'Position', [290, 80, 60, 20]);
                
                uicontrol(hPanelParams, 'Style', 'text', 'String', '(提示: 欠采样<200, 奈奎斯特=200, 过采样>200)', 'Position', [360, 80, 300, 20]);
                
            case 2 % A律编码
                uicontrol(hPanelParams, 'Style', 'text', 'String', '信号类型:', 'Position', [5, 60, 60, 20]);
                uicontrol(hPanelParams, 'Style', 'popupmenu', 'String', {'正弦波'}, 'Tag', 'popup_alaw_type', 'Position', [65, 60, 70, 20]);

                uicontrol(hPanelParams, 'Style', 'text', 'String', '幅度(0-1):', 'Position', [140, 60, 60, 20]);
                uicontrol(hPanelParams, 'Style', 'edit', 'String', '0.8', 'Tag', 'edit_alaw_amp', 'Position', [205, 60, 40, 20]);

                uicontrol(hPanelParams, 'Style', 'text', 'String', '频率(Hz):', 'Position', [250, 60, 50, 20]);
                uicontrol(hPanelParams, 'Style', 'edit', 'String', '3', 'Tag', 'edit_alaw_f', 'Position', [305, 60, 30, 20]);
                
                uicontrol(hPanelParams, 'Style', 'text', 'String', '采样率(Hz):', 'Position', [340, 60, 60, 20]);
                uicontrol(hPanelParams, 'Style', 'edit', 'String', '100', 'Tag', 'edit_alaw_fs', 'Position', [405, 60, 30, 20]);
                
                uicontrol(hPanelParams, 'Style', 'text', 'String', '时长(s):', 'Position', [440, 60, 40, 20]);
                uicontrol(hPanelParams, 'Style', 'edit', 'String', '1', 'Tag', 'edit_alaw_T', 'Position', [485, 60, 30, 20]);
                
            case 3 % 线路编码
                uicontrol(hPanelParams, 'Style', 'text', 'String', '二进制序列 (如 1011):', 'Position', [10, 80, 140, 20]);
                uicontrol(hPanelParams, 'Style', 'edit', 'String', '101100001', 'Tag', 'edit_bits', 'Position', [160, 80, 150, 20]);
                
                uicontrol(hPanelParams, 'Style', 'text', 'String', '码型:', 'Position', [330, 80, 80, 20]);
                uicontrol(hPanelParams, 'Style', 'popupmenu', 'String', {'AMI', 'HDB3', 'CMI', 'BPH'}, 'Tag', 'popup_code', 'Position', [420, 80, 80, 20]);
                
            case 4 % 数字调制
                uicontrol(hPanelParams, 'Style', 'text', 'String', '二进制序列:', 'Position', [10, 80, 80, 20]);
                uicontrol(hPanelParams, 'Style', 'edit', 'String', '1011010010', 'Tag', 'edit_mod_bits', 'Position', [100, 80, 100, 20]);
                
                uicontrol(hPanelParams, 'Style', 'text', 'String', '调制方式:', 'Position', [220, 80, 80, 20]);
                uicontrol(hPanelParams, 'Style', 'popupmenu', 'String', {'OOK', '2DPSK', 'QPSK'}, 'Tag', 'popup_mod', 'Position', [310, 80, 80, 20]);
        end
    end

    function run_indep_module(src, ~)
        hTab = src.Parent.Parent;
        hPopupMod = getappdata(hTab, 'hPopupMod');
        hPanelParams = getappdata(hTab, 'hPanelParams');
        hPanelPlots = getappdata(hTab, 'hPanelPlots');
        
        val = hPopupMod.Value;
        delete(hPanelPlots.Children); % 清除绘图
        
        try
            switch val
                case 1 % 采样
                    f_sig = str2double(get_param(hPanelParams, 'edit_f_sig'));
                    f_sample = str2double(get_param(hPanelParams, 'edit_f_sample'));
                    
                    T = 0.05; % 50ms
                    fs_sim = max(10000, 100*f_sig); % 仿真采样率
                    
                    [t, x] = gen_analog_signal(f_sig, 1, T, fs_sim);
                    [ts, xs] = sample_signal(t, x, f_sample);
                    
                    ax = axes(hPanelPlots, 'Position', [0.1, 0.1, 0.8, 0.8]);
                    plot(ax, t, x, 'b'); hold on;
                    stem(ax, ts, xs, 'r', 'filled');
                    legend(ax, '原始模拟信号', '采样点');
                    title(ax, sprintf('采样演示: 信号频率=%d Hz, 采样频率=%d Hz', f_sig, f_sample));
                    xlabel(ax, '时间 (s)');
                    grid(ax, 'on');
                    
                case 2 % A律
                    f_sig = str2double(get_param(hPanelParams, 'edit_alaw_f'));
                    f_sample = str2double(get_param(hPanelParams, 'edit_alaw_fs'));
                    amp = str2double(get_param(hPanelParams, 'edit_alaw_amp'));
                    T = str2double(get_param(hPanelParams, 'edit_alaw_T'));
                    
                    % 生成模拟信号
                    fs_sim = max(1000, 100*f_sig);
                    [t, x] = gen_analog_signal(f_sig, amp, T, fs_sim);
                    
                    % 采样
                    [ts, xs] = sample_signal(t, x, f_sample);
                    
                    % A律压缩编码
                    [code, q_val] = alaw_compress(xs);
                    
                    % 计算 A律压缩后的模拟值 (用于展示压大放小特性)
                    % 注意: q_val 是量化并扩张回来的值(x')，接近原始信号 x
                    % 而"压大放小"特性最直观的是看压缩后的信号 y
                    % y = Ax/(1+lnA) (x<1/A); y = (1+ln(Ax))/(1+lnA) (x>=1/A)
                    A_law = 87.6;
                    y_comp = zeros(size(xs));
                    for k=1:length(xs)
                        val = abs(xs(k));
                        if val < 1/A_law
                            y_k = (A_law * val) / (1 + log(A_law));
                        else
                            y_k = (1 + log(A_law * val)) / (1 + log(A_law));
                        end
                        y_comp(k) = sign(xs(k)) * y_k;
                    end
                    
                    % === 布局绘制 ===
                    % 1. 编码结果显示区 (顶部)
                    uicontrol(hPanelPlots, 'Style', 'text', 'String', '编码结果 (8位码流: 极性码+段落码+段内码)', ...
                        'Units', 'normalized', 'Position', [0.02, 0.92, 0.5, 0.05], ...
                        'HorizontalAlignment', 'left', 'FontWeight', 'bold', 'FontSize', 10);
                    
                    n_samples = length(xs);
                    % code 是 N x 8 矩阵
                    code_str_display = '';
                    for k=1:n_samples
                        code_str_display = [code_str_display sprintf('%d', code(k,:)) ' | ']; %#ok<AGROW>
                    end
                    
                    uicontrol(hPanelPlots, 'Style', 'edit', 'String', code_str_display, ...
                        'Units', 'normalized', 'Position', [0.02, 0.82, 0.96, 0.1], ...
                        'HorizontalAlignment', 'left', 'FontSize', 10, 'Max', 2); % Max>1 允许滚动
                        
                    % 2. 绘图区 (下部，左右并排)
                    % 左图：原始采样信号
                    ax1 = axes(hPanelPlots, 'Position', [0.05, 0.1, 0.42, 0.65]);
                    plot(ax1, t, x, 'b:', 'LineWidth', 0.5); hold(ax1, 'on');
                    stem(ax1, ts, xs, 'b', 'filled', 'LineWidth', 1.5); 
                    hold(ax1, 'off');
                    title(ax1, '原始采样信号'); 
                    grid(ax1, 'on'); ylim(ax1, [-1.2 1.2]);
                    ylabel(ax1, '幅值 (归一化)'); xlabel(ax1, '时间 (s)');
                    legend(ax1, {'模拟信号', '原始采样值'}, 'Location', 'best');
                    
                    % 右图：A律压缩后信号 (展示压大放小特性)
                    ax2 = axes(hPanelPlots, 'Position', [0.53, 0.1, 0.42, 0.65]);
                    
                    % 绘制压缩后的信号 y_comp
                    stem(ax2, ts, y_comp, 'r', 'filled', 'LineWidth', 1.5);
                    hold(ax2, 'on');
                    % 绘制原始信号的轮廓作为对比 (淡色)
                    plot(ax2, t, x, 'b:', 'LineWidth', 0.5);
                    % 绘制压缩信号的包络
                    % stairs(ax2, ts, y_comp, 'r--', 'LineWidth', 0.5);
                    hold(ax2, 'off');
                    
                    title(ax2, 'A律压缩后信号 (体现压大放小特性)');
                    grid(ax2, 'on'); ylim(ax2, [-1.2 1.2]);
                    ylabel(ax2, '幅值 (归一化)'); xlabel(ax2, '时间 (s)');
                    legend(ax2, {'压缩后信号', '原始信号对比'}, 'Location', 'best');
                    
                    % 控制台输出
                    fprintf('A律编码完成。共 %d 个样值。\n', n_samples);
                    
                case 3 % 线路编码
                    bits_str = get_param(hPanelParams, 'edit_bits');
                    bits = bits_str - '0';
                    code_idx = get_popup_idx(hPanelParams, 'popup_code');
                    
                    switch code_idx
                        case 1, symbols = code_ami(bits); name = 'AMI'; T_scale = 1;
                        case 2, symbols = code_hdb3(bits); name = 'HDB3'; T_scale = 1;
                        case 3, symbols = code_cmi(bits); name = 'CMI'; T_scale = 0.5;
                        case 4, symbols = code_bph(bits); name = 'BPH'; T_scale = 0.5;
                    end
                    
                    % 绘图
                    T_sym = 1 * T_scale;
                    fs_plot = 100;
                    [t_wave, y_wave] = draw_square_wave(symbols, T_sym, fs_plot);
                    
                    subplot(2,1,1, 'Parent', hPanelPlots);
                    stairs(0:length(bits)-1, bits, 'LineWidth', 2);
                    title('输入二进制序列'); ylim([-0.5 1.5]); grid on;
                    
                    subplot(2,1,2, 'Parent', hPanelPlots);
                    plot(t_wave, y_wave, 'LineWidth', 2);
                    title([name ' 编码波形']); ylim([-1.5 1.5]); grid on;
                    
                case 4 % 调制
                    bits_str = get_param(hPanelParams, 'edit_mod_bits');
                    bits = bits_str - '0';
                    mod_idx = get_popup_idx(hPanelParams, 'popup_mod');
                    
                    % 调整参数使波形更易观察
                    fc = 10;        % 降低载波频率，每个符号周期2个载波周期
                    fs_sim = 1000;
                    T_sym = 0.2;    % 增加符号周期，便于观察
                    
                    switch mod_idx
                        case 1 % OOK
                            [sig, t] = mod_ook(bits, fc, fs_sim, T_sym);
                            name = 'OOK';
                        case 2 % 2DPSK
                            [sig, t] = mod_2dpsk(bits, fc, fs_sim, T_sym);
                            name = '2DPSK';
                        case 3 % QPSK
                            [sig, t, I, Q] = mod_qpsk(bits, fc, fs_sim, T_sym);
                            name = 'QPSK';
                    end
                    
                    % 生成基带信号波形用于显示
                    samples_per_symbol = round(T_sym * fs_sim);
                    baseband = zeros(1, length(t));
                    for k = 1:length(bits)
                        idx_start = (k-1)*samples_per_symbol + 1;
                        idx_end = min(k*samples_per_symbol, length(t));
                        baseband(idx_start:idx_end) = bits(k);
                    end
                    
                    if mod_idx == 3
                        % QPSK: 左侧显示基带比特和调制信号，右侧显示星座图
                        
                        % QPSK: 每个符号对应2个比特，T_sym是符号周期
                        num_symbols = length(I);
                        samples_per_sym = round(T_sym * fs_sim);
                        
                        % 生成基带比特波形 (显示0/1)
                        % 每个符号周期内显示2个比特，所以每个比特占半个符号周期
                        baseband_bits = zeros(1, length(t));
                        for k = 1:length(bits)
                            % 计算每个比特在时间轴上的位置
                            % 第k个比特对应第ceil(k/2)个符号的前半或后半部分
                            sym_idx = ceil(k/2);  % 属于哪个符号
                            bit_in_sym = mod(k-1, 2);  % 符号内第0还是第1个比特
                            
                            t_start = (sym_idx-1)*T_sym + bit_in_sym*(T_sym/2);
                            t_end = t_start + T_sym/2;
                            
                            idx_start = round(t_start * fs_sim) + 1;
                            idx_end = min(round(t_end * fs_sim), length(t));
                            if idx_start <= length(t) && idx_start <= idx_end
                                baseband_bits(idx_start:idx_end) = bits(k);
                            end
                        end
                        
                        % 左上：基带二进制信号
                        ax1 = subplot(2,3,[1 2], 'Parent', hPanelPlots);
                        plot(t, baseband_bits, 'b', 'LineWidth', 1.5);
                        hold on;
                        % 添加符号分隔线（每个符号周期）
                        for k = 1:num_symbols-1
                            xline(k*T_sym, 'k-', 'LineWidth', 1.2);  % 符号边界用实线
                        end
                        % 添加比特分隔线（符号中间）
                        for k = 1:num_symbols
                            xline((k-0.5)*T_sym, 'k:', 'LineWidth', 0.5);  % 比特边界用虚线
                        end
                        % 标注每个符号对应的比特对
                        for k = 1:num_symbols
                            bit_pair = sprintf('%d%d', bits(2*k-1), bits(2*k));
                            text((k-0.5)*T_sym, 1.3, bit_pair, 'HorizontalAlignment', 'center', 'FontSize', 10, 'FontWeight', 'bold', 'Color', 'r');
                        end
                        hold off;
                        title(['QPSK 基带信号 (输入: ' bits_str ')']); 
                        ylim([-0.3 1.6]); xlim([0 t(end)]); grid on;
                        ylabel('比特值'); xlabel('时间 (s)');
                        
                        % 左下：调制信号
                        ax2 = subplot(2,3,[4 5], 'Parent', hPanelPlots);
                        plot(t, sig, 'r', 'LineWidth', 1.2);
                        hold on;
                        % 添加符号分隔线
                        for k = 1:num_symbols-1
                            xline(k*T_sym, 'k:', 'LineWidth', 0.8);
                        end
                        % 标注每个符号的相位
                        phase_labels = {'0°', '270°', '90°', '180°'};
                        for k = 1:num_symbols
                            symbol_val = bits(2*k-1)*2 + bits(2*k);
                            text((k-0.5)*T_sym, 1.25, phase_labels{symbol_val+1}, 'HorizontalAlignment', 'center', 'FontSize', 9, 'Color', [0.1 0.5 0.1]);
                        end
                        hold off;
                        title([name ' 调制信号 (载波频率=' num2str(fc) 'Hz, 每符号2周期)']); 
                        ylim([-1.5 1.5]); xlim([0 t(end)]); grid on;
                        ylabel('幅度'); xlabel('时间 (s)');
                        
                        % 右侧：星座图（占据右侧小区域）
                        ax_const = subplot(2,3,[3 6], 'Parent', hPanelPlots);
                        scatter(ax_const, I, Q, 80, 'b', 'filled'); 
                        hold(ax_const, 'on');
                        % 添加参考线
                        plot(ax_const, [-1.2 1.2], [0 0], 'k--', 'LineWidth', 0.5);
                        plot(ax_const, [0 0], [-1.2 1.2], 'k--', 'LineWidth', 0.5);
                        % 绘制单位圆
                        theta_circle = linspace(0, 2*pi, 100);
                        plot(ax_const, 0.7*cos(theta_circle), 0.7*sin(theta_circle), 'k:', 'LineWidth', 0.5);
                        % 标注理想星座点位置及对应比特 (格雷码映射)
                        plot(ax_const, [0.7 0 -0.7 0], [0 0.7 0 -0.7], 'ro', 'MarkerSize', 12, 'LineWidth', 2);
                        text(ax_const, 0.85, 0.1, '00', 'FontSize', 9, 'FontWeight', 'bold');
                        text(ax_const, 0.1, 0.85, '10', 'FontSize', 9, 'FontWeight', 'bold');
                        text(ax_const, -0.95, 0.1, '11', 'FontSize', 9, 'FontWeight', 'bold');
                        text(ax_const, 0.1, -0.85, '01', 'FontSize', 9, 'FontWeight', 'bold');
                        hold(ax_const, 'off');
                        title(ax_const, 'QPSK 星座图'); 
                        xlim(ax_const, [-1.2 1.2]); ylim(ax_const, [-1.2 1.2]); 
                        grid(ax_const, 'on');
                        xlabel(ax_const, 'I'); ylabel(ax_const, 'Q');
                        axis(ax_const, 'square');
                    else
                        % OOK/2DPSK: 显示基带信号和调制信号
                        num_bits = length(bits);
                        
                        ax1 = subplot(2,1,1, 'Parent', hPanelPlots);
                        plot(t, baseband, 'b', 'LineWidth', 1.5);
                        hold on;
                        % 添加符号分隔线
                        for k = 1:num_bits-1
                            xline(k*T_sym, 'k:', 'LineWidth', 0.8);
                        end
                        hold off;
                        title(['基带信号 (输入: ' bits_str ')']); 
                        ylim([-0.5 1.5]); xlim([0 t(end)]); grid on;
                        ylabel('幅度'); xlabel('时间 (s)');
                        
                        ax2 = subplot(2,1,2, 'Parent', hPanelPlots);
                        plot(t, sig, 'r', 'LineWidth', 1);
                        hold on;
                        % 添加符号分隔线
                        for k = 1:num_bits-1
                            xline(k*T_sym, 'k:', 'LineWidth', 0.8);
                        end
                        hold off;
                        title([name ' 调制信号 (载波频率=' num2str(fc) 'Hz)']); 
                        ylim([-1.5 1.5]); xlim([0 t(end)]); grid on;
                        ylabel('幅度'); xlabel('时间 (s)');
                    end
            end
        catch ME
            errordlg(['运行出错: ' ME.message']);
        end
    end

    function create_full_tab(parent)
        % 全系统仿真布局 - 增强版
        % 包含: 参数调节区 | 5节点波形区 | 结果输出区
        
        % === 1. 参数配置面板 (顶部) ===
        hPanelConfig = uipanel(parent, 'Title', '【系统参数配置】', ...
            'Position', [0.01, 0.82, 0.68, 0.17], 'FontWeight', 'bold');
        
        % --- 1.1 信号源参数 ---
        uicontrol(hPanelConfig, 'Style', 'text', 'String', '信号源参数', ...
            'Position', [10, 85, 80, 18], 'FontWeight', 'bold', 'ForegroundColor', [0 0.4 0.8]);
        
        uicontrol(hPanelConfig, 'Style', 'text', 'String', '频率(Hz):', 'Position', [10, 60, 55, 18]);
        uicontrol(hPanelConfig, 'Style', 'edit', 'String', '50', 'Tag', 'full_f_sig', 'Position', [65, 60, 40, 20]);
        
        uicontrol(hPanelConfig, 'Style', 'text', 'String', '幅度:', 'Position', [110, 60, 35, 18]);
        uicontrol(hPanelConfig, 'Style', 'edit', 'String', '0.8', 'Tag', 'full_amp', 'Position', [145, 60, 35, 20]);
        
        uicontrol(hPanelConfig, 'Style', 'text', 'String', '采样率(Hz):', 'Position', [10, 35, 65, 18]);
        uicontrol(hPanelConfig, 'Style', 'edit', 'String', '200', 'Tag', 'full_fs', 'Position', [75, 35, 40, 20]);
        
        uicontrol(hPanelConfig, 'Style', 'text', 'String', '时长(s):', 'Position', [120, 35, 45, 18]);
        uicontrol(hPanelConfig, 'Style', 'edit', 'String', '0.2', 'Tag', 'full_dur', 'Position', [165, 35, 35, 20]);
        
        % 分隔线
        uicontrol(hPanelConfig, 'Style', 'text', 'String', '|', 'Position', [205, 35, 10, 70], 'FontSize', 14);
        
        % --- 1.2 编码/调制参数 ---
        uicontrol(hPanelConfig, 'Style', 'text', 'String', '编码/调制', ...
            'Position', [220, 85, 80, 18], 'FontWeight', 'bold', 'ForegroundColor', [0 0.4 0.8]);
        
        uicontrol(hPanelConfig, 'Style', 'text', 'String', '线路编码:', 'Position', [220, 60, 55, 18]);
        uicontrol(hPanelConfig, 'Style', 'popupmenu', 'String', {'无', 'AMI', 'HDB3', 'CMI', 'BPH'}, ...
                  'Tag', 'full_code', 'Position', [275, 60, 70, 20]);
                  
        uicontrol(hPanelConfig, 'Style', 'text', 'String', '数字调制:', 'Position', [220, 35, 55, 18]);
        uicontrol(hPanelConfig, 'Style', 'popupmenu', 'String', {'无', 'OOK', '2DPSK', 'QPSK'}, ...
                  'Tag', 'full_mod', 'Position', [275, 35, 70, 20]);
        
        % 分隔线
        uicontrol(hPanelConfig, 'Style', 'text', 'String', '|', 'Position', [350, 35, 10, 70], 'FontSize', 14);
        
        % --- 1.3 信道参数 ---
        uicontrol(hPanelConfig, 'Style', 'text', 'String', '信道参数', ...
            'Position', [365, 85, 80, 18], 'FontWeight', 'bold', 'ForegroundColor', [0 0.4 0.8]);
        
        uicontrol(hPanelConfig, 'Style', 'text', 'String', '信噪比:', 'Position', [365, 60, 45, 18]);
        hSliderSNR = uicontrol(hPanelConfig, 'Style', 'slider', 'Min', -20, 'Max', 30, 'Value', 5, ...
                  'Position', [410, 60, 120, 18], 'Tag', 'full_snr_slider', 'Callback', @update_snr_text);
        hTextSNR = uicontrol(hPanelConfig, 'Style', 'text', 'String', '5.0 dB', ...
                  'Position', [535, 60, 55, 18], 'Tag', 'full_snr_text', 'FontWeight', 'bold');
        setappdata(hSliderSNR, 'hTextSNR', hTextSNR);
        
        uicontrol(hPanelConfig, 'Style', 'text', 'String', '范围: -20~30 dB', 'Position', [410, 40, 100, 16], 'FontSize', 8);
        
        % 分隔线
        uicontrol(hPanelConfig, 'Style', 'text', 'String', '|', 'Position', [595, 35, 10, 70], 'FontSize', 14);
        
        % --- 1.4 控制按钮 ---
        uicontrol(hPanelConfig, 'Style', 'pushbutton', 'String', '开始仿真', ...
                  'Position', [610, 50, 90, 45], 'FontSize', 11, 'FontWeight', 'bold', ...
                  'BackgroundColor', [0.2 0.7 0.3], 'ForegroundColor', 'w', ...
                  'Callback', @run_full_system);
                  
        uicontrol(hPanelConfig, 'Style', 'pushbutton', 'String', 'BER-SNR曲线', ...
                  'Position', [610, 5, 90, 40], 'FontSize', 9, ...
                  'Callback', @run_ber_snr_curve);
                  
        uicontrol(hPanelConfig, 'Style', 'pushbutton', 'String', '帮助', ...
                  'Position', [705, 50, 50, 45], 'FontSize', 10, ...
                  'Callback', @show_full_help);
                  
        uicontrol(hPanelConfig, 'Style', 'pushbutton', 'String', '重置', ...
                  'Position', [705, 5, 50, 40], 'FontSize', 10, ...
                  'Callback', @reset_full_system);

        % === 2. 结果输出面板 (右上角) ===
        hPanelRes = uipanel(parent, 'Title', '【仿真结果】', ...
            'Position', [0.70, 0.82, 0.29, 0.17], 'FontWeight', 'bold');
        
        % 仿真状态
        uicontrol(hPanelRes, 'Style', 'text', 'String', '状态:', 'Position', [10, 85, 35, 18]);
        uicontrol(hPanelRes, 'Style', 'text', 'String', '待命', 'Tag', 'full_status', ...
            'Position', [45, 85, 80, 18], 'FontWeight', 'bold', 'ForegroundColor', [0.5 0.5 0.5]);
        
        uicontrol(hPanelRes, 'Style', 'text', 'String', '耗时:', 'Position', [130, 85, 35, 18]);
        uicontrol(hPanelRes, 'Style', 'text', 'String', '0.00 s', 'Tag', 'full_time', ...
            'Position', [165, 85, 60, 18]);
        
        % BER结果 (大字体突出显示)
        uicontrol(hPanelRes, 'Style', 'text', 'String', '误码率 BER:', ...
            'Position', [10, 55, 80, 22], 'FontSize', 10, 'FontWeight', 'bold');
        uicontrol(hPanelRes, 'Style', 'text', 'String', 'N/A', 'Tag', 'full_ber', ...
            'Position', [90, 55, 130, 22], 'FontSize', 12, 'FontWeight', 'bold', 'ForegroundColor', 'r');
        
        % 误码统计公式
        uicontrol(hPanelRes, 'Style', 'text', 'String', '统计: 错误位 / 总位数', ...
            'Position', [10, 30, 130, 16], 'FontSize', 8);
        uicontrol(hPanelRes, 'Style', 'text', 'String', '0 / 0 = N/A', 'Tag', 'full_err_stats', ...
            'Position', [10, 10, 210, 18], 'FontSize', 9, 'ForegroundColor', [0 0.3 0.6]);
                  
        % === 3. 波形显示区 (中部占主体) ===
        hPanelFullPlots = uipanel(parent, 'Title', '【各节点波形】 (可使用工具栏缩放/平移)', ...
            'Position', [0.01, 0.01, 0.98, 0.80], 'FontWeight', 'bold');
        
        % 存储句柄
        setappdata(parent, 'hPanelConfig', hPanelConfig);
        setappdata(parent, 'hPanelRes', hPanelRes);
        setappdata(parent, 'hPanelFullPlots', hPanelFullPlots);
        setappdata(parent, 'hSliderSNR', hSliderSNR);
    end

    function update_snr_text(src, ~)
        hText = getappdata(src, 'hTextSNR');
        set(hText, 'String', sprintf('%.1f dB', src.Value));
    end

    function show_full_help(~, ~)
        msg = {'=== 全系统仿真说明 ===', ...
               '', ...
               '【信号流程】', ...
               '  模拟信源 → 采样 → A律PCM编码 → 线路编码/调制', ...
               '  → 信道(AWGN) → 解码/解调 → A律译码 → 信号重建', ...
               '', ...
               '【参数设置】', ...
               '  • 信号源: 设置正弦波频率、幅度、采样率和时长', ...
               '  • 编码/调制: 选择线路编码(AMI/HDB3/CMI/BPH)或数字调制(OOK/2DPSK/QPSK)', ...
               '  • 信道: 通过滑块调整信噪比(SNR)', ...
               '', ...
               '【波形显示】', ...
               '  5个关键节点波形:', ...
               '  1. 原始信号 - 模拟信源与采样点', ...
               '  2. 调制/编码信号 - 发送端输出波形', ...
               '  3. 信道后信号 - 加噪后的接收波形', ...
               '  4. 解调/解码信号 - 恢复的数字信号', ...
               '  5. 重建信号 - 最终输出与原始对比', ...
               '', ...
               '【BER-SNR曲线】', ...
               '  点击按钮可绘制误码率随信噪比变化曲线', ...
               '', ...
               '【操作提示】', ...
               '  • 使用图形工具栏进行缩放/平移', ...
               '  • 点击"重置"恢复默认参数'};
        msgbox(msg, '仿真帮助', 'help');
    end

    function run_full_system(src, ~)
        % 全系统仿真主函数 - 增强版
        % 显示5个关键节点波形 + 详细结果统计
        
        hTab = src.Parent.Parent;
        hPanelConfig = getappdata(hTab, 'hPanelConfig');
        hPanelRes = getappdata(hTab, 'hPanelRes');
        hPanelFullPlots = getappdata(hTab, 'hPanelFullPlots');
        
        % 更新状态为运行中
        hStatus = findobj(hPanelRes, 'Tag', 'full_status');
        set(hStatus, 'String', '运行中...', 'ForegroundColor', [0.8 0.5 0]);
        drawnow;
        
        tic; % 开始计时
        
        try
            % === 1. 获取参数 ===
            f_sig = str2double(get_param(hPanelConfig, 'full_f_sig'));
            amp = str2double(get_param(hPanelConfig, 'full_amp'));
            f_sample = str2double(get_param(hPanelConfig, 'full_fs'));
            T_duration = str2double(get_param(hPanelConfig, 'full_dur'));
            
            code_idx = get_popup_idx(hPanelConfig, 'full_code'); % 1=无
            mod_idx = get_popup_idx(hPanelConfig, 'full_mod');   % 1=无
            
            hSliderSNR = findobj(hPanelConfig, 'Tag', 'full_snr_slider');
            snr_db = hSliderSNR.Value;
            
            % 参数校验
            if mod_idx == 1 && code_idx == 1
                set(hStatus, 'String', '参数错误', 'ForegroundColor', 'r');
                msgbox('请选择一种调制方式或线路编码。', '提示', 'warn');
                return;
            end
            
            % 如果同时选择了线路编码和调制，优先使用调制，并提示用户
            if mod_idx > 1 && code_idx > 1
                % 自动将线路编码设为"无"
                set(findobj(hPanelConfig, 'Tag', 'full_code'), 'Value', 1);
                code_idx = 1;
            end
            
            % 仿真采样率
            fs_sim = 160000;
            
            % === 2. 信源与PCM编码 ===
            [t, x_analog] = gen_analog_signal(f_sig, amp, T_duration, fs_sim);
            [ts, xs] = sample_signal(t, x_analog, f_sample);
            [code_bin, ~] = alaw_compress(xs);
            tx_bits = reshape(code_bin', 1, []);
            
            % 清除绘图区
            delete(hPanelFullPlots.Children);
            
            % === 节点1: 原始信号与采样 ===
            ax1 = subplot(2, 3, 1, 'Parent', hPanelFullPlots);
            plot(ax1, t*1000, x_analog, 'b', 'LineWidth', 0.8); hold(ax1, 'on');
            stem(ax1, ts*1000, xs, 'r', 'filled', 'MarkerSize', 3);
            hold(ax1, 'off');
            title(ax1, sprintf('① 原始信号与采样 (f=%.0fHz, fs=%.0fHz)', f_sig, f_sample));
            xlabel(ax1, '时间 (ms)'); ylabel(ax1, '幅度');
            legend(ax1, '模拟信号', '采样点', 'Location', 'best');
            grid(ax1, 'on'); axis(ax1, 'tight');
            
            % 初始化变量
            rx_bits = [];
            tx_sig = []; rx_sig = [];
            t_mod = [];
            mod_name = '';
            
            if mod_idx > 1
                % === 频带传输模式 ===
                bit_rate = f_sample * 8;
                T_bit = 1 / bit_rate;
                % 载波频率设为比特率的整数倍，确保每比特周期内有完整载波周期
                fc = bit_rate * 4;  % 每比特4个载波周期
                
                switch mod_idx
                    case 2 % OOK
                        [tx_sig, t_mod] = mod_ook(tx_bits, fc, fs_sim, T_bit);
                        mod_name = 'OOK';
                        T_sym_demod = T_bit;
                    case 3 % 2DPSK
                        [tx_sig, t_mod] = mod_2dpsk(tx_bits, fc, fs_sim, T_bit);
                        mod_name = '2DPSK';
                        T_sym_demod = T_bit;
                    case 4 % QPSK
                        T_qpsk_sym = 2 * T_bit;
                        [tx_sig, t_mod, ~, ~] = mod_qpsk(tx_bits, fc, fs_sim, T_qpsk_sym);
                        mod_name = 'QPSK';
                        T_sym_demod = T_qpsk_sym;
                end
                
                % 加噪
                rx_sig = awgn_channel(tx_sig, snr_db);
                
                % 解调
                switch mod_idx
                    case 2
                        rx_bits = demod_ook(rx_sig, fc, fs_sim, T_sym_demod);
                    case 3
                        rx_bits = demod_2dpsk(rx_sig, fc, fs_sim, T_sym_demod);
                    case 4
                        [rx_bits, I_rx, Q_rx] = demod_qpsk(rx_sig, fc, fs_sim, T_sym_demod);
                end
                
                % 对齐长度
                len_bits = length(tx_bits);
                if length(rx_bits) > len_bits
                    rx_bits = rx_bits(1:len_bits);
                elseif length(rx_bits) < len_bits
                    rx_bits = [rx_bits zeros(1, len_bits-length(rx_bits))];
                end
                
                % === 节点2: 调制信号 ===
                ax2 = subplot(2, 3, 2, 'Parent', hPanelFullPlots);
                t_show = min(20 * T_bit, t_mod(end));
                idx_show = t_mod <= t_show;
                plot(ax2, t_mod(idx_show)*1000, tx_sig(idx_show), 'b', 'LineWidth', 0.8);
                title(ax2, sprintf('② %s调制信号 (fc=%.0fHz)', mod_name, fc));
                xlabel(ax2, '时间 (ms)'); ylabel(ax2, '幅度');
                grid(ax2, 'on'); axis(ax2, 'tight');
                
                % === 节点3: 加噪后信号 ===
                ax3 = subplot(2, 3, 3, 'Parent', hPanelFullPlots);
                plot(ax3, t_mod(idx_show)*1000, rx_sig(idx_show), 'Color', [0.8 0.3 0.1], 'LineWidth', 0.8);
                title(ax3, sprintf('③ 信道输出 (SNR=%.1fdB)', snr_db));
                xlabel(ax3, '时间 (ms)'); ylabel(ax3, '幅度');
                grid(ax3, 'on'); axis(ax3, 'tight');
                
                % === 节点4: 解调信号/星座图 ===
                ax4 = subplot(2, 3, 4, 'Parent', hPanelFullPlots);
                if mod_idx == 4 && exist('I_rx', 'var') && ~isempty(I_rx)
                    % QPSK显示星座图
                    scatter(ax4, I_rx, Q_rx, 15, 'b', 'filled', 'MarkerFaceAlpha', 0.5);
                    hold(ax4, 'on');
                    plot(ax4, [0.7 0 -0.7 0], [0 0.7 0 -0.7], 'rx', 'LineWidth', 2, 'MarkerSize', 10);
                    theta_c = linspace(0, 2*pi, 100);
                    plot(ax4, 0.7*cos(theta_c), 0.7*sin(theta_c), 'k:', 'LineWidth', 0.5);
                    hold(ax4, 'off');
                    title(ax4, '④ QPSK接收星座图');
                    xlabel(ax4, 'I'); ylabel(ax4, 'Q');
                    axis(ax4, 'equal'); xlim(ax4, [-1.5 1.5]); ylim(ax4, [-1.5 1.5]);
                    grid(ax4, 'on');
                else
                    % 显示解调后比特对比
                    num_show = min(50, length(tx_bits));
                    stem(ax4, 1:num_show, tx_bits(1:num_show), 'b', 'MarkerSize', 4); hold(ax4, 'on');
                    stem(ax4, 1:num_show, rx_bits(1:num_show) + 0.05, 'r', 'MarkerSize', 3);
                    hold(ax4, 'off');
                    legend(ax4, '发送', '接收', 'Location', 'best');
                    title(ax4, '④ 解调比特对比 (前50位)');
                    xlabel(ax4, '比特索引'); ylabel(ax4, '值');
                    ylim(ax4, [-0.2 1.3]); grid(ax4, 'on');
                end
                
            elseif code_idx > 1
                % === 基带传输模式 ===
                switch code_idx
                    case 2, symbols = code_ami(tx_bits); mod_name='AMI'; T_scale = 1;
                    case 3, symbols = code_hdb3(tx_bits); mod_name='HDB3'; T_scale = 1;
                    case 4, symbols = code_cmi(tx_bits); mod_name='CMI'; T_scale = 0.5;
                    case 5, symbols = code_bph(tx_bits); mod_name='BPH'; T_scale = 0.5;
                end
                
                T_sym = (1/(8*f_sample)) * T_scale;
                [t_wave, y_wave] = draw_square_wave(symbols, T_sym, fs_sim);
                tx_sig = y_wave;
                t_mod = t_wave;
                
                % 加噪
                rx_sig = awgn_channel(y_wave, snr_db);
                
                % 解码
                samples_per_sym = round(T_sym * fs_sim);
                num_syms = floor(length(rx_sig) / samples_per_sym);
                rx_bits_decoded = zeros(1, length(tx_bits));
                
                if code_idx == 2 % AMI
                    for k = 1:min(num_syms, length(tx_bits))
                        idx = round((k-0.5)*samples_per_sym);
                        if abs(rx_sig(idx)) > 0.5
                            rx_bits_decoded(k) = 1;
                        end
                    end
                    rx_bits = rx_bits_decoded;
                    
                elseif code_idx == 4 % CMI
                    samples_per_bit = samples_per_sym * 2;
                    num_bits_rx = floor(length(rx_sig) / samples_per_bit);
                    for k = 1:min(num_bits_rx, length(tx_bits))
                        idx1 = (k-1)*samples_per_bit + round(samples_per_bit/4);
                        idx2 = (k-1)*samples_per_bit + round(3*samples_per_bit/4);
                        if sign(rx_sig(idx1)) == sign(rx_sig(idx2))
                            rx_bits_decoded(k) = 1;
                        end
                    end
                    rx_bits = rx_bits_decoded;
                    
                elseif code_idx == 5 % BPH
                    samples_per_bit = samples_per_sym * 2;
                    num_bits_rx = floor(length(rx_sig) / samples_per_bit);
                    for k = 1:min(num_bits_rx, length(tx_bits))
                        idx1 = (k-1)*samples_per_bit + round(samples_per_bit/4);
                        idx2 = (k-1)*samples_per_bit + round(3*samples_per_bit/4);
                        if rx_sig(idx1) > rx_sig(idx2)
                            rx_bits_decoded(k) = 1;
                        end
                    end
                    rx_bits = rx_bits_decoded;
                    
                elseif code_idx == 3 % HDB3
                    rx_syms = zeros(1, length(tx_bits));
                    for k = 1:min(num_syms, length(tx_bits))
                        idx = round((k-0.5)*samples_per_sym);
                        val = rx_sig(idx);
                        if val > 0.5
                            rx_syms(k) = 1;
                        elseif val < -0.5
                            rx_syms(k) = -1;
                        end
                    end
                    rx_bits = decode_hdb3(rx_syms);
                end
                
                % 对齐长度
                if length(rx_bits) > length(tx_bits)
                    rx_bits = rx_bits(1:length(tx_bits));
                elseif length(rx_bits) < length(tx_bits)
                    rx_bits = [rx_bits zeros(1, length(tx_bits)-length(rx_bits))];
                end
                
                % === 节点2: 编码波形 ===
                ax2 = subplot(2, 3, 2, 'Parent', hPanelFullPlots);
                t_show = min(0.03, t_wave(end));
                idx_show = t_wave <= t_show;
                plot(ax2, t_wave(idx_show)*1000, y_wave(idx_show), 'b', 'LineWidth', 1.2);
                title(ax2, sprintf('② %s编码波形', mod_name));
                xlabel(ax2, '时间 (ms)'); ylabel(ax2, '幅度');
                ylim(ax2, [-1.5 1.5]); grid(ax2, 'on');
                
                % === 节点3: 加噪后波形 ===
                ax3 = subplot(2, 3, 3, 'Parent', hPanelFullPlots);
                plot(ax3, t_wave(idx_show)*1000, rx_sig(idx_show), 'Color', [0.8 0.3 0.1], 'LineWidth', 1);
                title(ax3, sprintf('③ 信道输出 (SNR=%.1fdB)', snr_db));
                xlabel(ax3, '时间 (ms)'); ylabel(ax3, '幅度');
                ylim(ax3, [-2 2]); grid(ax3, 'on');
                
                % === 节点4: 解码比特 ===
                ax4 = subplot(2, 3, 4, 'Parent', hPanelFullPlots);
                num_show = min(50, length(tx_bits));
                stem(ax4, 1:num_show, tx_bits(1:num_show), 'b', 'MarkerSize', 4); hold(ax4, 'on');
                stem(ax4, 1:num_show, rx_bits(1:num_show) + 0.05, 'r', 'MarkerSize', 3);
                hold(ax4, 'off');
                legend(ax4, '发送', '接收', 'Location', 'best');
                title(ax4, '④ 解码比特对比 (前50位)');
                xlabel(ax4, '比特索引'); ylabel(ax4, '值');
                ylim(ax4, [-0.2 1.3]); grid(ax4, 'on');
            end
            
            % === 节点5: 误码分布与信号重建 ===
            if ~isempty(rx_bits)
                % 计算BER
                [ber, num_err] = calc_ber(tx_bits, rx_bits);
                total_bits = length(tx_bits);
                
                % 误码分布图
                ax5 = subplot(2, 3, 5, 'Parent', hPanelFullPlots);
                err_pos = abs(tx_bits - rx_bits);
                stem(ax5, 1:length(err_pos), err_pos, 'r', 'Marker', '.', 'MarkerSize', 8);
                title(ax5, sprintf('⑤ 误码分布 (共%d个错误)', num_err));
                xlabel(ax5, '比特索引'); ylabel(ax5, '错误(1=误码)');
                ylim(ax5, [-0.1 1.2]); grid(ax5, 'on');
                
                % 信号重建对比
                ax6 = subplot(2, 3, 6, 'Parent', hPanelFullPlots);
                x_recon = alaw_expand(rx_bits);
                % x_recon 长度 = 采样点数, 应与 xs 和 ts 对应
                len_recon = min(length(x_recon), length(xs));
                % 绘制原始采样值和重建值的对比
                plot(ax6, ts(1:len_recon)*1000, xs(1:len_recon), 'b-o', 'LineWidth', 1, 'MarkerSize', 4); 
                hold(ax6, 'on');
                plot(ax6, ts(1:len_recon)*1000, x_recon(1:len_recon)', 'r-x', 'LineWidth', 1.2, 'MarkerSize', 4);
                hold(ax6, 'off');
                legend(ax6, '原始采样值', '重建信号', 'Location', 'best');
                title(ax6, '⑥ 信号重建对比');
                xlabel(ax6, '时间 (ms)'); ylabel(ax6, '幅度');
                grid(ax6, 'on'); axis(ax6, 'tight');
                
                % 更新结果显示
                hBER = findobj(hPanelRes, 'Tag', 'full_ber');
                if ber == 0
                    set(hBER, 'String', '0 (无误码)', 'ForegroundColor', [0 0.6 0]);
                else
                    set(hBER, 'String', sprintf('%.4e', ber), 'ForegroundColor', 'r');
                end
                
                hStats = findobj(hPanelRes, 'Tag', 'full_err_stats');
                set(hStats, 'String', sprintf('%d / %d = %.6f', num_err, total_bits, ber));
            end
            
            % 更新仿真时长和状态
            elapsed = toc;
            hTime = findobj(hPanelRes, 'Tag', 'full_time');
            set(hTime, 'String', sprintf('%.2f s', elapsed));
            set(hStatus, 'String', '完成', 'ForegroundColor', [0 0.6 0]);
            
        catch ME
            set(hStatus, 'String', '出错', 'ForegroundColor', 'r');
            errordlg(['仿真出错: ' ME.message], '错误');
            disp(ME.getReport());
        end
    end
    
    function reset_full_system(src, ~)
        % 重置全系统参数
        hTab = src.Parent.Parent;
        hPanelConfig = getappdata(hTab, 'hPanelConfig');
        hPanelRes = getappdata(hTab, 'hPanelRes');
        hPanelFullPlots = getappdata(hTab, 'hPanelFullPlots');
        
        % 重置参数
        set(findobj(hPanelConfig, 'Tag', 'full_f_sig'), 'String', '50');
        set(findobj(hPanelConfig, 'Tag', 'full_amp'), 'String', '0.8');
        set(findobj(hPanelConfig, 'Tag', 'full_fs'), 'String', '200');
        set(findobj(hPanelConfig, 'Tag', 'full_dur'), 'String', '0.2');
        set(findobj(hPanelConfig, 'Tag', 'full_code'), 'Value', 1);
        set(findobj(hPanelConfig, 'Tag', 'full_mod'), 'Value', 1);
        
        hSlider = findobj(hPanelConfig, 'Tag', 'full_snr_slider');
        set(hSlider, 'Value', 5);
        set(findobj(hPanelConfig, 'Tag', 'full_snr_text'), 'String', '5.0 dB');
        
        % 重置结果
        set(findobj(hPanelRes, 'Tag', 'full_status'), 'String', '待命', 'ForegroundColor', [0.5 0.5 0.5]);
        set(findobj(hPanelRes, 'Tag', 'full_time'), 'String', '0.00 s');
        set(findobj(hPanelRes, 'Tag', 'full_ber'), 'String', 'N/A', 'ForegroundColor', 'r');
        set(findobj(hPanelRes, 'Tag', 'full_err_stats'), 'String', '0 / 0 = N/A');
        
        % 清除绘图
        delete(hPanelFullPlots.Children);
    end
    
    function run_ber_snr_curve(src, ~)
        % 绘制BER-SNR曲线
        hTab = src.Parent.Parent;
        hPanelConfig = getappdata(hTab, 'hPanelConfig');
        hPanelRes = getappdata(hTab, 'hPanelRes');
        
        % 更新状态
        hStatus = findobj(hPanelRes, 'Tag', 'full_status');
        set(hStatus, 'String', 'BER曲线计算中...', 'ForegroundColor', [0.8 0.5 0]);
        drawnow;
        
        try
            % 获取参数
            f_sig = str2double(get_param(hPanelConfig, 'full_f_sig'));
            amp = str2double(get_param(hPanelConfig, 'full_amp'));
            f_sample = str2double(get_param(hPanelConfig, 'full_fs'));
            T_duration = str2double(get_param(hPanelConfig, 'full_dur'));
            
            code_idx = get_popup_idx(hPanelConfig, 'full_code');
            mod_idx = get_popup_idx(hPanelConfig, 'full_mod');
            
            if mod_idx == 1 && code_idx == 1
                set(hStatus, 'String', '参数错误', 'ForegroundColor', 'r');
                msgbox('请选择一种调制方式或线路编码。', '提示', 'warn');
                return;
            end
            
            % SNR范围 (扩展到更低值以显示数字调制的误码)
            snr_range = -15:2:25;
            ber_values = zeros(size(snr_range));
            
            fs_sim = 160000;
            
            % 生成信号（只生成一次）
            [t, x_analog] = gen_analog_signal(f_sig, amp, T_duration, fs_sim);
            [ts, xs] = sample_signal(t, x_analog, f_sample);
            [code_bin, ~] = alaw_compress(xs);
            tx_bits = reshape(code_bin', 1, []);
            
            % 进度显示
            hw = waitbar(0, '计算BER-SNR曲线...');
            
            for i = 1:length(snr_range)
                snr_db = snr_range(i);
                
                if mod_idx > 1
                    % 频带传输
                    bit_rate = f_sample * 8;
                    T_bit = 1 / bit_rate;
                    fc = bit_rate * 4;  % 每比特4个载波周期
                    
                    switch mod_idx
                        case 2
                            [tx_sig, ~] = mod_ook(tx_bits, fc, fs_sim, T_bit);
                            rx_sig = awgn_channel(tx_sig, snr_db);
                            rx_bits = demod_ook(rx_sig, fc, fs_sim, T_bit);
                        case 3
                            [tx_sig, ~] = mod_2dpsk(tx_bits, fc, fs_sim, T_bit);
                            rx_sig = awgn_channel(tx_sig, snr_db);
                            rx_bits = demod_2dpsk(rx_sig, fc, fs_sim, T_bit);
                        case 4
                            T_qpsk_sym = 2 * T_bit;
                            [tx_sig, ~, ~, ~] = mod_qpsk(tx_bits, fc, fs_sim, T_qpsk_sym);
                            rx_sig = awgn_channel(tx_sig, snr_db);
                            [rx_bits, ~, ~] = demod_qpsk(rx_sig, fc, fs_sim, T_qpsk_sym);
                    end
                else
                    % 基带传输
                    switch code_idx
                        case 2, symbols = code_ami(tx_bits); T_scale = 1;
                        case 3, symbols = code_hdb3(tx_bits); T_scale = 1;
                        case 4, symbols = code_cmi(tx_bits); T_scale = 0.5;
                        case 5, symbols = code_bph(tx_bits); T_scale = 0.5;
                    end
                    
                    T_sym = (1/(8*f_sample)) * T_scale;
                    [~, y_wave] = draw_square_wave(symbols, T_sym, fs_sim);
                    rx_sig = awgn_channel(y_wave, snr_db);
                    
                    samples_per_sym = round(T_sym * fs_sim);
                    num_syms = floor(length(rx_sig) / samples_per_sym);
                    rx_bits = zeros(1, length(tx_bits));
                    
                    if code_idx == 2 % AMI
                        for k = 1:min(num_syms, length(tx_bits))
                            idx = round((k-0.5)*samples_per_sym);
                            if abs(rx_sig(idx)) > 0.5, rx_bits(k) = 1; end
                        end
                    elseif code_idx == 4 % CMI
                        samples_per_bit = samples_per_sym * 2;
                        for k = 1:min(floor(length(rx_sig)/samples_per_bit), length(tx_bits))
                            idx1 = (k-1)*samples_per_bit + round(samples_per_bit/4);
                            idx2 = (k-1)*samples_per_bit + round(3*samples_per_bit/4);
                            if sign(rx_sig(idx1)) == sign(rx_sig(idx2)), rx_bits(k) = 1; end
                        end
                    elseif code_idx == 5 % BPH
                        samples_per_bit = samples_per_sym * 2;
                        for k = 1:min(floor(length(rx_sig)/samples_per_bit), length(tx_bits))
                            idx1 = (k-1)*samples_per_bit + round(samples_per_bit/4);
                            idx2 = (k-1)*samples_per_bit + round(3*samples_per_bit/4);
                            if rx_sig(idx1) > rx_sig(idx2), rx_bits(k) = 1; end
                        end
                    elseif code_idx == 3 % HDB3
                        rx_syms = zeros(1, length(tx_bits));
                        for k = 1:min(num_syms, length(tx_bits))
                            idx = round((k-0.5)*samples_per_sym);
                            if rx_sig(idx) > 0.5, rx_syms(k) = 1;
                            elseif rx_sig(idx) < -0.5, rx_syms(k) = -1; end
                        end
                        rx_bits = decode_hdb3(rx_syms);
                    end
                end
                
                % 对齐并计算BER
                if length(rx_bits) > length(tx_bits)
                    rx_bits = rx_bits(1:length(tx_bits));
                elseif length(rx_bits) < length(tx_bits)
                    rx_bits = [rx_bits zeros(1, length(tx_bits)-length(rx_bits))];
                end
                
                [ber, ~] = calc_ber(tx_bits, rx_bits);
                ber_values(i) = max(ber, 1e-6); % 避免log(0)
                
                waitbar(i/length(snr_range), hw);
            end
            
            close(hw);
            
            % 绘制BER-SNR曲线（新窗口）
            figure('Name', 'BER-SNR 曲线', 'NumberTitle', 'off', 'Position', [300 200 600 450]);
            semilogy(snr_range, ber_values, 'b-o', 'LineWidth', 1.5, 'MarkerFaceColor', 'b');
            grid on;
            xlabel('SNR (dB)', 'FontSize', 11);
            ylabel('BER (对数坐标)', 'FontSize', 11);
            
            if mod_idx > 1
                mod_names = {'', 'OOK', '2DPSK', 'QPSK'};
                title_str = sprintf('误码率曲线 - %s调制', mod_names{mod_idx});
            else
                code_names = {'', 'AMI', 'HDB3', 'CMI', 'BPH'};
                title_str = sprintf('误码率曲线 - %s编码', code_names{code_idx});
            end
            title(title_str, 'FontSize', 12);
            
            % 标注关键点
            hold on;
            for i = 1:length(snr_range)
                if ber_values(i) < 0.1 && ber_values(i) > 1e-5
                    text(snr_range(i)+0.5, ber_values(i), sprintf('%.2e', ber_values(i)), 'FontSize', 8);
                end
            end
            hold off;
            
            set(hStatus, 'String', '曲线完成', 'ForegroundColor', [0 0.6 0]);
            
        catch ME
            if exist('hw', 'var'), close(hw); end
            set(hStatus, 'String', '曲线出错', 'ForegroundColor', 'r');
            errordlg(['计算出错: ' ME.message], '错误');
        end
    end

    % 工具函数
    function val = get_param(parent, tag)
        h = findobj(parent, 'Tag', tag);
        val = h.String;
    end

    function idx = get_popup_idx(parent, tag)
        h = findobj(parent, 'Tag', tag);
        idx = h.Value;
    end

end
