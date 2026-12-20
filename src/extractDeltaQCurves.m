function Q = extractDeltaQCurves(cells, N)
%EXTRACTDELTAQCURVES Delta Q(V) curves of all cells for Figure 1 (c, d).
%   Q = EXTRACTDELTAQCURVES(cells, N) returns
%     Q.V      1000-by-1 voltage grid (V), 3.5 V -> 2.0 V
%     Q.dQ     nCells-by-1000 matrix, dQ = Q_N(V) - Q_10(V) in Ah
%              (the same curve that the dQ_* features of extractFeatures use)
%     Q.life   nCells-by-1 cycle life (cycles)
%     Q.set    nCells-by-1 string ("train" | "primary" | "secondary")
%     Q.N      horizon used
%   The result is small (~1 MB), so it is saved next to the feature tables
%   (results/features/deltaQ_N100.mat) and Figure 1 can be drawn without
%   the 2.4 GB raw dataset:
%     cells = downloadData('data');
%     Q = extractDeltaQCurves(cells, 100);
%     save(fullfile('results', 'features', 'deltaQ_N100.mat'), 'Q');

if nargin < 2, N = 100; end
n = numel(cells);
Q.V = cells(1).Vdlin(:);
Q.dQ = nan(n, numel(Q.V));
Q.life = nan(n, 1);
Q.set = strings(n, 1);
Q.N = N;
for i = 1:n
    c = cells(i);
    cyc = c.summary.cycle(:);
    k = @(m) find(cyc == m, 1);
    Q.dQ(i, :) = (c.cycles(k(N)).Qdlin(:) - c.cycles(k(10)).Qdlin(:))';
    Q.life(i) = double(c.cycle_life);
    Q.set(i) = string(c.set);
end
end
