function inspectData(S)
%INSPECTDATA Print the structure of the loaded dataset (optional helper).
%   INSPECTDATA(S) lists the top-level variables of S, then the fields of
%   the first cell, its 'summary' and 'cycles' sub-structures. Used
%   to confirm the field layout assumed by downloadData.m and
%   extractFeatures.m.
%
%   Usage:  S = load('data/batteryDischargeData.mat'); inspectData(S)
%
%   Already known from the MathWorks example: variables trainData /
%   valData / testData; summary fields cycle, QDischarge, IR, chargetime;
%   cycles fields t, T, Qdlin, Vdlin. Points to check:
%     1. numel(summary.cycle) == numel(cycles)?  (index alignment)
%     2. Is summary.cycle(1) equal to 1 or 2?
%     3. Length of Qdlin (expected 1000) and order of Vdlin (3.5 -> 2.0 V?)
%     4. Unit of cycles(j).t (minutes or seconds?)
%   Answers (2026-12-07): 1. yes  2. 1  3. 1000, 3.5 -> 2.0 V (Vdlin is a
%   per-cell field, not in cycles)  4. minutes.

vars = fieldnames(S);
fprintf('Top-level variables:\n'); disp(vars);
c = S.(vars{1});
fprintf('Class of %s: %s, size %s\n', vars{1}, class(c), mat2str(size(c)));
if isstruct(c)
    fprintf('\nFields of one cell:\n'); disp(fieldnames(c(1)));
    if isfield(c(1), 'summary')
        fprintf('\nsummary fields:\n'); disp(c(1).summary);
    end
    if isfield(c(1), 'cycles')
        fprintf('\ncycles fields:\n'); disp(fieldnames(c(1).cycles));
    end
end
end
