function plotFigure1(F, mi, selected, miThr, opts)
%PLOTFIGURE1 Figure 2 of the paper: (a) Pearson correlation, (b) MI ranking, (c) pairplot.
%   PLOTFIGURE1(F, mi, selected, miThr, opts) uses TRAINING cells only.
%   miThr is the permutation-test threshold from selectByMI (dashed line).
%   Saves results/Figure2.png|pdf (panels a,b) and Figure2c.png|pdf (paper numbering).

S = projectStyle();
Ftr = F(F.Set == "train", :);
nonFeature = ["CellID" "Set" "CycleLife" "LogLife"];
feat = setdiff(string(F.Properties.VariableNames), nonFeature, 'stable');
vars = [feat "LogLife"];
labels = strrep(vars, '_', '\_');

% ---- (a) Pearson correlation, lower triangle ---------------------------
C = corr(Ftr{:, vars}, 'Rows', 'pairwise');
C(triu(true(size(C)), 1)) = NaN;

fig = figure('Units', 'centimeters', 'Position', [2 2 S.width2col 9]);
tl = tiledlayout(fig, 1, 2, 'TileSpacing', 'compact', 'Padding', 'compact');

ax = nexttile(tl);
im = imagesc(ax, C);
im.AlphaData = ~isnan(C);
colormap(ax, S.divergingMap); clim(ax, [-1 1]); colorbar(ax);
axis(ax, 'square');
set(ax, 'XTick', 1:numel(vars), 'XTickLabel', labels, 'XTickLabelRotation', 90, ...
        'YTick', 1:numel(vars), 'YTickLabel', labels, 'FontSize', S.fontSize - 2);
title(ax, '(a) Pearson correlation');

% ---- (b) Mutual information ranking ------------------------------------
ax = nexttile(tl);
[miSorted, order] = sort(mi, 'ascend');
bh = barh(ax, miSorted, 'FaceColor', 'flat');
bh.CData = repmat([0.75 0.75 0.75], numel(mi), 1);
bh.CData(selected(order), :) = repmat(S.color.ElasticNet, nnz(selected), 1);
xline(ax, miThr, '--k', 'p = 0.05', 'LabelVerticalAlignment', 'bottom', ...
    'FontSize', S.fontSize - 2);
set(ax, 'YTick', 1:numel(mi), 'YTickLabel', strrep(feat(order), '_', '\_'), ...
        'FontSize', S.fontSize - 1);
xlim(ax, [0 1.1 * max([mi(:); miThr])]);   % longest bar no longer touches the frame
xlabel(ax, 'Mutual information with log_{10}(cycle life) (nats)');
title(ax, '(b) Mutual information');
saveFigure(fig, "Figure2", opts);

% ---- (c) Pairplot of the top-4 MI features + target --------------------
[~, top] = maxk(mi, 4);
pv = [feat(top) "LogLife"];
fig2 = figure('Units', 'centimeters', 'Position', [2 2 S.width2col 15]);
% Large-valued columns (e.g. T_integral ~ 1.7e5) are rescaled and the
% factor is written in the label; MATLAB's own axis exponent ("x10^5")
% otherwise collides with the axis label.
Z = Ftr{:, pv};
lab = strrep(pv, '_', '\_');
for j = 1:numel(pv)
    k = floor(log10(max(abs(Z(:, j)))));
    if abs(k) >= 3
        Z(:, j) = Z(:, j) / 10^k;
        lab(j) = lab(j) + sprintf(' (\\times10^{%d})', k);
    end
end
[~, AX] = plotmatrix(Z);
for j = 1:numel(pv)
    xlabel(AX(end, j), lab(j));
    ylabel(AX(j, 1), lab(j));
end
saveFigure(fig2, "Figure2c", opts);
end
