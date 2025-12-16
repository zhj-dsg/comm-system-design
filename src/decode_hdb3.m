function bits = decode_hdb3(symbols)
% DECODE_HDB3 三阶高密度双极性码 (HDB3) 解码
%
% 功能描述:
%   将 HDB3 编码的符号序列解码还原为原始二进制比特序列。
%   解码过程通过检测"极性破坏" (V脉冲) 来识别被替换的 0000 序列。
%
% 调用格式:
%   bits = decode_hdb3(symbols)
%
% 输入参数:
%   symbols - HDB3 符号向量 (1×N)
%             元素为 -1, 0, 或 +1
%
% 输出参数:
%   bits - 解码后的二进制比特向量 (1×N)
%          元素为 0 或 1
%
% HDB3解码原理:
%   1. 检测极性破坏 (Violation)
%      - 相邻两个非零脉冲极性相同 → 后者为V脉冲
%   
%   2. 识别替换码型
%      - V脉冲位置的前3位是000 → 原来是 000V → 替换为 0000
%      - V脉冲位置的前3位是B00 → 原来是 B00V → 都替换为 0000
%   
%   3. 输出规则
%      - 非零符号 → 1 (除了V和B脉冲)
%      - 零符号 → 0
%
% 解码步骤:
%   ┌────────────────────────────────────────────────────────┐
%   │ 1. 找到所有非零脉冲的位置                              │
%   │ 2. 检查相邻脉冲极性:                                   │
%   │    - 若极性相同 → 找到V脉冲                            │
%   │    - 将V脉冲置为0                                      │
%   │    - 若V前第3个位置也是脉冲 → 那是B脉冲，也置为0      │
%   │ 3. 将结果转换: 非零→1, 零→0                           │
%   └────────────────────────────────────────────────────────┘
%
% 示例:
%   编码后:  + 0 0 0 + - 0 0 0 -
%   检测V:       发现位置5处 '+'与前一脉冲'+'同极性 → V
%            发现位置10处'-'与前一脉冲'-'同极性 → V
%   替换后:  + 0 0 0 0 - 0 0 0 0
%   解码:    1 0 0 0 0 1 0 0 0 0
%
% 使用示例:
%   % 编码再解码测试
%   orig_bits = [1 0 0 0 0 1 0 0 0 0 1];
%   symbols = code_hdb3(orig_bits);
%   decoded = decode_hdb3(symbols);
%   isequal(orig_bits, decoded)  % 应返回 true
%
% 相关函数:
%   code_hdb3 - HDB3编码
%
% 作者: CommSystemDesign 项目组
% 版本: 1.0
% 日期: 2024-12

    n = length(symbols);
    
    % 复制输入，避免修改原数据
    decoded_syms = symbols;
    
    % === 1. 找到所有非零脉冲的位置 ===
    p_idx = find(symbols ~= 0);
    
    % 如果没有非零脉冲，全是0
    if isempty(p_idx)
        bits = zeros(1, n);
        return;
    end
    
    % === 2. 检测极性破坏，找出V脉冲并消除 ===
    % 遍历相邻的非零脉冲对
    for k = 2:length(p_idx)
        curr_idx = p_idx(k);    % 当前脉冲位置
        prev_idx = p_idx(k-1);  % 前一个脉冲位置
        
        % 检查是否极性相同 (极性破坏)
        if symbols(curr_idx) == symbols(prev_idx)
            % === 发现V脉冲 ===
            % 将V脉冲位置还原为0
            decoded_syms(curr_idx) = 0;
            
            % 检查是否存在B脉冲
            % B脉冲位于V脉冲前3个位置
            % 条件: 前一个脉冲恰好在 curr_idx - 3 处
            if curr_idx - 3 == prev_idx
                % 这是 B00V 模式，前一个脉冲是B脉冲
                decoded_syms(prev_idx) = 0;  % 消除B脉冲
            end
            % 否则是 000V 模式，无需额外处理
        end
    end
    
    % === 3. 转换为二进制 ===
    % 非零值 → 1, 零值 → 0
    bits = abs(decoded_syms);
    bits(bits > 0) = 1;
end
