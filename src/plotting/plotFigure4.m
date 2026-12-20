function plotFigure4(H, opts)
%PLOTFIGURE4 Figure 6 of the paper: prediction-horizon study (key novelty figure).
%   PLOTFIGURE4(H, opts) with H from runHorizonStudy:
%     (a) secondary-test MAPE vs number of cycles used, one line per model,
%         plus the Severson et al. 'discharge' model at N = 100 (8.6 %)
%     (b) heatmap of normalised global importance, features x horizons

S = projectStyle();
fig = figure('Units', 'centimeters', 'Position', [2 2 S.width2col 8.5]);
tl = tiledlayout(fig, 1, 2, 'TileSpacing', 'compact', 'Padding', 'compact');

% ---- (a) error vs horizon ------------------------------------------------
% Values above yCap (e.g. MLR at N = 50 in early runs) would squash the
% other curves. They are drawn AT the cap as an upward triangle with their
% true value written next to it, and the caption must say so.
yCap = 60;                                       % % MAPE; 60 keeps every final value (max 55.2 %) on scale
if isfield(opts, 'fig4MaxMAPE'), yCap = opts.fig4MaxMAPE; end
ax = nexttile(tl); hold(ax, 'on');
M = H.metrics(H.metrics.Set == "Secondary test", :);
keys = unique(M.ModelKey, 'stable');
anyClipped = false;
for m = 1:numel(keys)
    r = M(M.ModelKey == keys(m), :);
    c = S.color.(char(keys(m)));
    y = min(r.MAPE, yCap);
    plot(ax, r.N, y, '-o', 'Color', c, 'MarkerFaceColor', c, ...
        'MarkerSize', 4, 'DisplayName', r.Model(1));
    clip = r.MAPE > yCap;
    if any(clip)
        anyClipped = true;
        plot(ax, r.N(clip), y(clip), '^', 'Color', c, 'MarkerFaceColor', c, ...
            'MarkerSize', 7, 'HandleVisibility', 'off');
        % label ABOVE the triangle so it never overlaps the marker or line
        text(ax, r.N(clip), y(clip) + 0.04 * yCap, compose('%.0f%%', r.MAPE(clip)), ...
            'Color', c, 'FontSize', S.fontSize - 2, ...
            'VerticalAlignment', 'bottom', 'HorizontalAlignment', 'center');
    end
end
plot(ax, 100, 8.6, 'kp', 'MarkerSize', 10, 'MarkerFaceColor', 'k', ...
    'DisplayName', 'Severson et al. (discharge)');
% Label at the bottom-left of the line: at short horizons the curves lie
% ABOVE 15%, so the space just below the line on the left is free.
yline(ax, 15, ':k', '15%', 'HandleVisibility', 'off', ...
    'LabelHorizontalAlignment', 'left', 'LabelVerticalAlignment', 'bottom', ...
    'FontSize', S.fontSize - 2);
ylim(ax, [0 yCap * 1.12]);   % head room for any clipped-value label
xlim(ax, [min(H.horizons) - 5, max(H.horizons) + 5]);
xlabel(ax, 'Cycles used for prediction, N'); ylabel(ax, 'Secondary-test MAPE (%)');
xticks(ax, H.horizons); grid(ax, 'on'); box(ax, 'on');
% Legend placed in the layout's north tile, centred over both panels, so
% it is never cut at the figure edge (it was clipped on the left before).
lgd = legend(ax, 'NumColumns', 5, 'FontSize', S.fontSize - 2, 'Box', 'off');
lgd.Layout.Tile = 'north';
title(ax, '(a) Error vs prediction horizon');
if anyClipped
    fprintf(['Figure 6a: values above %g%% are drawn at the cap (triangles, true value ' ...
             'printed). Mention this in the caption.\n'], yCap);
end

% ---- (b) importance vs horizon -------------------------------------------
ax = nexttile(tl);
imagesc(ax, H.importance, 'AlphaData', ~isnan(H.importance));
colormap(ax, parula); cb = colorbar(ax); cb.Label.String = 'Normalised importance';
set(ax, 'XTick', 1:numel(H.horizons), 'XTickLabel', H.horizons, ...
        'YTick', 1:numel(H.featureNames), ...
        'YTickLabel', strrep(H.featureNames, '_', '\_'), 'FontSize', S.fontSize - 2);
xlabel(ax, 'N (cycles)');
title(ax, '(b) Feature importance vs horizon');

saveFigure(fig, "Figure6", opts);   % paper numbering: Fig 6 = horizon study
end
