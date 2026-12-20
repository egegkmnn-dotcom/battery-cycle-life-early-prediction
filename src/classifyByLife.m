function C = classifyByLife(H, threshold, opts)
%CLASSIFYBYLIFE Short- vs long-lived classification from the regression models.
%   C = CLASSIFYBYLIFE(H, threshold, opts) uses the per-cell test
%   predictions of the horizon study (H.predictions from runHorizonStudy)
%   and classifies every test cell (43 primary + 40 secondary) as
%   short-lived (cycle life <= threshold) or long-lived, both from the
%   observed and from the predicted cycle life. threshold = 550 cycles is
%   the class boundary used by Severson et al. (2019).
%
%   C is a long table: N, ModelKey, Accuracy (%), Errors, nTest,
%   ShortRecall (%) = share of the observed short-lived cells that are
%   recognised, and the wide accuracy table (rows N, columns models) is
%   written to results/Table6_Classification.xlsx (Section 3.5.1).
%
%   The test sets are used only for this evaluation; no model is refitted.

P = H.predictions;
keys = unique(P.ModelKey, 'stable');
Ns = unique(P.N)';
rows = {};
for N = Ns
    for k = 1:numel(keys)
        m = P(P.N == N & P.ModelKey == keys(k), :);
        obsShort  = m.Observed  <= threshold;
        predShort = m.Predicted <= threshold;
        acc = 100 * mean(obsShort == predShort);
        rec = 100 * sum(obsShort & predShort) / max(sum(obsShort), 1);
        rows(end+1, :) = {N, keys(k), acc, sum(obsShort ~= predShort), ...
            height(m), sum(obsShort), rec}; %#ok<AGROW>
    end
end
C = cell2table(rows, 'VariableNames', ...
    {'N', 'ModelKey', 'Accuracy', 'Errors', 'nTest', 'nShort', 'ShortRecall'});

W = unstack(C(:, {'N', 'ModelKey', 'Accuracy'}), 'Accuracy', 'ModelKey');
fprintf('Classification accuracy (%%) of the test cells, threshold %d cycles:\n', threshold);
disp(W);
if nargin >= 3
    writetable(W, fullfile(opts.resultsDir, 'Table6_Classification.xlsx'));
end
end
