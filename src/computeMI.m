function [mi, thr] = computeMI(X, y, nBins, nPerm, seed)
%COMPUTEMI Mutual information between each column of X and y, with a
%permutation-test selection threshold.
%   [mi, thr] = COMPUTEMI(X, y) discretises every variable into 4
%   EQUAL-FREQUENCY bins (quantile bins, by rank) and returns the Shannon
%   mutual information (in nats) as a 1-by-p vector. thr is the 95th
%   percentile of the MI obtained after randomly permuting y 500 times
%   (pooled over all features). A feature is kept when mi > thr, i.e. its
%   dependence on y is significant at about p < 0.05.
%   Call it on TRAINING data only (leakage rule).
%
%   [mi, thr] = COMPUTEMI(X, y, nBins, nPerm, seed) changes the defaults
%   (nBins = 4, nPerm = 500, seed = 42).
%
%   Why not "MI > 20% of max MI" with 10 equal-width bins?
%   With only 41 training cells a 10x10 table has ~0.4 cells per bin, so
%   every feature gets a large, upward-biased MI and the relative threshold
%   kept 20 of 20 features. Equal-width bins also put almost all cells in
%   one bin when a feature has outliers (e.g. Qfit_slope_2toN). Equal-
%   frequency bins remove the outlier problem, and because every variable
%   then has the same uniform marginal, one pooled permutation null is a
%   fair threshold for all features. A simulation with 41 cells and 20
%   features (5 informative, 15 weak or noise) kept a median of 5 features
%   with this rule, versus 20 with the old one.
%
%   Report text (Section 3.1): "MI was estimated with four equal-frequency
%   bins; features whose MI exceeded the 95th percentile of a 500-fold
%   permutation null distribution were retained."

if nargin < 3 || isempty(nBins), nBins = 4;   end
if nargin < 4 || isempty(nPerm), nPerm = 500; end
if nargin < 5 || isempty(seed),  seed  = 42;  end

n = size(X, 1);
p = size(X, 2);
yb = quantileBins(y, nBins);
Xb = zeros(n, p);
for j = 1:p
    Xb(:, j) = quantileBins(X(:, j), nBins);
end

mi = zeros(1, p);
for j = 1:p
    mi(j) = binnedMI(Xb(:, j), yb, nBins);
end

if nargout > 1
    s = RandStream('mt19937ar', 'Seed', seed);   % own stream: global rng untouched
    null = zeros(nPerm, p);
    for r = 1:nPerm
        yp = yb(randperm(s, n));
        for j = 1:p
            null(r, j) = binnedMI(Xb(:, j), yp, nBins);
        end
    end
    thr = prctile(null(:), 95);
end
end

function b = quantileBins(v, B)
% Equal-frequency bins 1..B from ranks (ties share the average rank).
r = tiedrank(v(:));
b = min(floor((r - 1) * B / numel(v)), B - 1) + 1;
end

function m = binnedMI(xb, yb, B)
Pxy = accumarray([xb yb], 1, [B B]) / numel(xb);
PxPy = sum(Pxy, 2) * sum(Pxy, 1);
nz = Pxy > 0;
m = sum(Pxy(nz) .* log(Pxy(nz) ./ PxPy(nz)));
end
