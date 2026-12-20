function [keep, mi, thr] = selectByMI(D, opts)
%SELECTBYMI Mutual-information feature selection on the TRAINING set.
%   [keep, mi, thr] = SELECTBYMI(D, opts) with D from splitData.
%     keep  1-by-p logical mask: mi > thr (permutation test, p < 0.05)
%     mi    1-by-p mutual information with log10(cycle life)
%     thr   permutation-null 95th percentile (see computeMI)
%   If fewer than opts.minFeatures features pass, the opts.minFeatures
%   features with the highest MI are kept instead (a warning says so).
%   Used by both main (N = 100) and runHorizonStudy (every N), so the
%   selection rule is identical everywhere.

[mi, thr] = computeMI(D.Xtrain, D.ytrain, [], [], opts.seed);
keep = mi > thr;
if nnz(keep) < opts.minFeatures
    warning('selectByMI:fewFeatures', ...
        'Only %d feature(s) pass the MI permutation test; keeping the top %d by MI.', ...
        nnz(keep), opts.minFeatures);
    [~, top] = maxk(mi, opts.minFeatures);
    keep(top) = true;
end
end
