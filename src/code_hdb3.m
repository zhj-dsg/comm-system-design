function symbols = code_hdb3(bits)
% CODE_HDB3 三阶高密度双极性码 (HDB3) 编码
%
% 功能描述:
%   将二进制数据编码为 HDB3 (High Density Bipolar of order 3) 码型。
%   HDB3是AMI的改进版本，通过特殊的替换规则解决了AMI在长连0时
%   无法提取时钟的问题。
%
% 调用格式:
%   symbols = code_hdb3(bits)
%
% 输入参数:
%   bits - 二进制比特向量 (1×N)
%          元素为 0 或 1
%
% 输出参数:
%   symbols - HDB3 符号向量 (1×N)
%             元素为 -1, 0, 或 +1
%
% HDB3编码规则:
%   1. 基本规则: 同AMI，'0'→0电平，'1'→交替极性
%   
%   2. 特殊规则: 当出现连续4个0时，用特殊码型替换:
%      
%      ┌──────────────────────────────────────────────────┐
%      │ 从上一个V脉冲以来的    │       替换码型         │
%      │ 非零脉冲个数 (1或B)    │   (原来的 0000)        │
%      ├──────────────────────────────────────────────────┤
%      │      奇数个            │        000V            │
%      │      偶数个            │        B00V            │
%      └──────────────────────────────────────────────────┘
%      
%      其中:
%      - V (Violation): 破坏脉冲，与前一脉冲极性相同
%      - B (Balance): 调节脉冲，与前一脉冲极性相反
%
% 替换示例:
%   原始位:    1 0 0 0 0 1 0 0 0 0 1
%   AMI编码:   + 0 0 0 0 - 0 0 0 0 +
%   HDB3编码:  + 0 0 0 + - 0 0 0 -  (V脉冲产生极性破坏)
%              └──000V──┘   └000V┘
%
% HDB3特性:
%   优点:
%   - 解决AMI长连0问题，保证时钟提取
%   - 保持无直流分量特性
%   - 可检测错误 (通过V脉冲位置)
%   - 最多连续3个0，保证足够的跳变密度
%
%   缺点:
%   - 编解码比AMI复杂
%   - 需要记忆状态
%
% 应用场景:
%   - 2Mbit/s PCM基群接口 (E1)
%   - 数字传输系统
%
% 使用示例:
%   bits = [1 0 0 0 0 1 0 0 0 0 1];
%   symbols = code_hdb3(bits);
%   disp(symbols);
%
% 相关函数:
%   decode_hdb3 - HDB3解码
%   code_ami - AMI编码
%
% 作者: CommSystemDesign 项目组
% 版本: 1.0
% 日期: 2024-12

    n = length(bits);
    symbols = zeros(1, n);
    
    % === 状态变量初始化 ===
    % 上一个非零脉冲的极性 (假设初始为 -1，则第一个脉冲为 +1)
    last_pulse = -1;
    
    % 自上次替换(V脉冲)以来的脉冲计数 (包括1和B)
    % 用于判断下一次替换使用 000V 还是 B00V
    pulse_count = 0;
    
    % === 主编码循环 ===
    i = 1;
    while i <= n
        % 检测连续4个0
        if i <= n-3 && all(bits(i:i+3) == 0)
            % === 发现 0000 序列，需要替换 ===
            
            if mod(pulse_count, 2) == 1
                % 奇数个脉冲 → 使用 000V 替换
                % V与前一脉冲极性相同 (破坏AMI规则)
                symbols(i) = 0;
                symbols(i+1) = 0;
                symbols(i+2) = 0;
                symbols(i+3) = last_pulse;  % V脉冲 (与前脉冲同极性)
                
                % 重置脉冲计数
                pulse_count = 0;
                % last_pulse 保持不变
            else
                % 偶数个脉冲 → 使用 B00V 替换
                % B与前一脉冲极性相反，V与B极性相同
                symbols(i) = -last_pulse;   % B脉冲 (与前脉冲反极性)
                last_pulse = symbols(i);    % 更新极性
                
                symbols(i+1) = 0;
                symbols(i+2) = 0;
                
                symbols(i+3) = last_pulse;  % V脉冲 (与B同极性，即与前前脉冲同极性)
                
                % 重置脉冲计数
                pulse_count = 0;
            end
            
            i = i + 4;  % 跳过这4位
            
        else
            % === 普通位处理 (AMI规则) ===
            if bits(i) == 1
                % '1' → 交替极性脉冲
                symbols(i) = -last_pulse;
                last_pulse = symbols(i);
                pulse_count = pulse_count + 1;  % 计数+1
            else
                % '0' → 零电平
                symbols(i) = 0;
            end
            
            i = i + 1;
        end
    end
end
