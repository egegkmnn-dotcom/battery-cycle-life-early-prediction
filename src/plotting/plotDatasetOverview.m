function plotDatasetOverview(F, opts)
%PLOTDATASETOVERVIEW Figure 1: dataset overview (Section 2.1).
%   PLOTDATASETOVERVIEW(F, opts) with the feature table F draws
%     (a) cycle life in cycles and (b) log10(cycle life), the model target,
%         as histograms stacked by data set (train / primary / secondary);
%   and, if results/features/deltaQ_N100.mat exists (see
%   extractDeltaQCurves),
%     (c) the Delta Q_100-10(V) curves of all cells, coloured by cycle life,
%     (d) var(Delta Q_100-10(V)) versus cycle life (log-log), the single
%         strongest early-life signal reported by Severson et al. (2019).
%   Saves results/Figure1.png|pdf.

S = projectStyle();
sets   = ["train" "primary" "secondary"];
labels = ["Training (41)" "Primary test (43)" "Secondary test (40)"];
cols   = [S.setColor.train; S.setColor.primary; S.setColor.secondary];
dqFile = fullfile(opts.featureDir, 'deltaQ_N100.mat');
haveDQ = isfile(dqFile);

if haveDQ, rows = 2; h = 13; else, rows = 1; h = 6.5; end
fig = figure('Units', 'centimeters', 'Position', [2 2 S.width2col h]);
tl = tiledlayout(fig, rows, 2, 'TileSpacing', 'compact', 'Padding', 'compact');

% ---- (a, b) target distribution ------------------------------------------
panels = {F.CycleLife, 0:100:2300, 'Cycle life (cycles)', '(a) Cycle life'; ...
          log10(F.CycleLife), 2.1:0.05:3.4, 'log_{10}(cycle life)', '(b) Model target'};
for p = 1:2
    [x, edges, xl, ttl] = panels{p, :};
    counts = zeros(numel(edges) - 1, numel(sets));
    for s = 1:numel(sets)
        counts(:, s) = histcounts(x(F.Set == sets(s)), edges);
    end
    ax = nexttile(tl);
    b = bar(ax, edges(1:end-1) + diff(edges) / 2, counts, 1, 'stacked', 'EdgeColor', 'w');
    for s = 1:numel(sets)
        b(s).FaceColor = cols(s, :);
        b(s).DisplayName = labels(s);
    end
    xlabel(ax, xl); ylabel(ax, 'Number of cells');
    title(ax, ttl); box(ax, 'on'); grid(ax, 'on');
    xlim(ax, edges([1 end]));
    ylim(ax, [0 1.12 * max(sum(counts, 2))]);   % head room above the tallest bar
    if p == 1
        legend(ax, b, 'Location', 'northeast', 'Box', 'off', 'FontSize', S.fontSize - 1);
    end
end

% ---- (c, d) Delta Q(V) ---------------------------------------------------
if haveDQ
    L = load(dqFile, 'Q'); Q = L.Q;
    logLife = log10(Q.life);
    cmap = parula(256);
    lim = [min(logLife) max(logLife)];
    idx = @(v) 1 + round((v - lim(1)) / diff(lim) * 255);

    ax = nexttile(tl); hold(ax, 'on');
    [~, order] = sort(logLife, 'descend');      % short-lived cells drawn on top
    for i = order'
        plot(ax, Q.V, Q.dQ(i, :), 'Color', cmap(idx(logLife(i)), :), 'LineWidth', 0.6);
    end
    colormap(ax, cmap); clim(ax, lim);
    cb = colorbar(ax);
    tk = [200 300 500 1000 2000];
    tk = tk(log10(tk) >= lim(1) & log10(tk) <= lim(2));
    cb.Ticks = log10(tk); cb.TickLabels = string(tk);
    cb.Label.String = 'Cycle life';
    set(ax, 'XDir', 'reverse');                 % discharge runs from 3.5 V to 2.0 V
    xlim(ax, [2.0 3.5]);
    xlabel(ax, 'Voltage (V)');
    ylabel(ax, sprintf('\\DeltaQ_{%d-10}(V) (Ah)', Q.N));
    title(ax, '(c) Change of the discharge curve');
    box(ax, 'on'); grid(ax, 'on');

    ax = nexttile(tl); hold(ax, 'on');
    v = var(Q.dQ, 0, 2);
    for s = 1:numel(sets)
        m = Q.set == sets(s);
        scatter(ax, v(m), Q.life(m), 14, cols(s, :), 'filled', ...
            'Marker', S.setMarker.(sets(s)), 'MarkerEdgeColor', 'none', ...
            'DisplayName', labels(s));
    end
    set(ax, 'XScale', 'log', 'YScale', 'log');
    xlim(ax, [min(v) / 1.6, max(v) * 1.6]);     % no marker on the frame
    ylim(ax, [100 3000]);
    rho = corr(log10(v), logLife);
    text(ax, 0.05, 0.08, sprintf('\\rho = %.2f (all 124 cells)', rho), ...
        'Units', 'normalized', 'FontSize', S.fontSize);
    xlabel(ax, sprintf('var(\\DeltaQ_{%d-10}(V)) (Ah^2)', Q.N));
    ylabel(ax, 'Cycle life (cycles)');
    title(ax, '(d) Variance of \DeltaQ(V) vs. cycle life');
    box(ax, 'on'); grid(ax, 'on');
    fprintf('Figure 1d: Pearson correlation log10 var(dQ) vs log10 life = %.3f\n', rho);
end
set(findall(fig, '-property', 'FontSize'), 'FontSize', S.fontSize);
saveFigure(fig, "Figure1", opts);
end
