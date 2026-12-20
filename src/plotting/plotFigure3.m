function plotFigure3(E, D, opts)
%PLOTFIGURE3 Figure 5 of the paper: explainability of the best model.
%   PLOTFIGURE3(E, D, opts) with E from explainModel:
%     (a) global permutation importance with 95% CI
%     (b) SHAP summary (one dot per secondary-test cell, colour = value)
%     (c) local SHAP for the shortest- and longest-lived test cells

S = projectStyle();
names = strrep(E.featureNames, '_', '\_');
p = numel(names);
[~, order] = sort(E.importance, 'ascend');

fig = figure('Units', 'centimeters', 'Position', [2 2 S.width2col 16]);
tl = tiledlayout(fig, 2, 2, 'TileSpacing', 'compact', 'Padding', 'compact');

% ---- (a) global importance ---------------------------------------------
ax = nexttile(tl);
% Plotted in units of 1e-3 so MATLAB's axis exponent does not collide
% with the x-label.
sc = 1e3;
barh(ax, sc * E.importance(order), 'FaceColor', S.color.ElasticNet); hold(ax, 'on');
errorbar(ax, sc * E.importance(order), 1:p, sc * E.importanceCI(order), 'horizontal', ...
    'LineStyle', 'none', 'Color', 'k');
set(ax, 'YTick', 1:p, 'YTickLabel', names(order), 'FontSize', S.fontSize - 1);
xlabel(ax, 'Increase in test MSE when permuted (\times10^{-3})');
title(ax, '(a) Global importance (permutation)');

% ---- (b) SHAP summary ----------------------------------------------------
ax = nexttile(tl); hold(ax, 'on');
for j = 1:p
    k = order(j);
    v = E.Xquery(:, k);
    swarmchart(ax, E.shap(:, k), j * ones(size(v)), 12, v, 'filled', ...
        'YJitter', 'density', 'YJitterWidth', 0.6);
end
colormap(ax, S.divergingMap);
clim(ax, [-2 2]);   % one extreme cell otherwise stretches the scale and washes out the colours
cb = colorbar(ax); cb.Label.String = 'Feature value (standardised, clipped at \pm2)';
xline(ax, 0, 'k-');
set(ax, 'YTick', 1:p, 'YTickLabel', names(order), 'FontSize', S.fontSize - 1);
xlabel(ax, 'SHAP value (log_{10} cycles)');
title(ax, '(b) SHAP summary');

% ---- (c) local SHAP: shortest vs longest-lived secondary cell -----------
ax = nexttile(tl, [1 2]);
[~, iShort] = min(D.ysecondary);
[~, iLong]  = max(D.ysecondary);
barh(ax, [E.shap(iShort, order)' E.shap(iLong, order)']);
set(ax, 'YTick', 1:p, 'YTickLabel', names(order), 'FontSize', S.fontSize - 1);
legend(ax, sprintf('Short-lived cell (%.0f cycles)', 10^D.ysecondary(iShort)), ...
           sprintf('Long-lived cell (%.0f cycles)', 10^D.ysecondary(iLong)), ...
           'Location', 'northeast');   % southeast covered the bottom bars
xlabel(ax, 'SHAP value (log_{10} cycles)');
title(ax, sprintf('(c) Local explanations, %s', E.modelName));

saveFigure(fig, "Figure5", opts);   % paper numbering: Fig 5 = explainability
end
