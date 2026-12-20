function plotFigure2(models, D, bestKey, opts)
%PLOTFIGURE2 Figure 3 of the paper: parity plot, observed vs predicted cycle life.
%   PLOTFIGURE2(models, D, bestKey, opts) draws one panel each for
%     (a) Elastic Net (reproduction of Severson et al.)
%     (b) the best model (bestKey)
%     (c) GPR with 95% prediction intervals on the test cells
%   (panel (c) is merged into (b) when GPR is the best model).
%   Log-log axes, 1:1 line and +/-15% error band.

S = projectStyle();
keys = unique({'ElasticNet', bestKey, 'GPR'}, 'stable');
nP = numel(keys);
fig = figure('Units', 'centimeters', 'Position', [2 2 S.width2col 6.5 + (nP == 2) * 2]);
tl = tiledlayout(fig, 1, nP, 'TileSpacing', 'compact', 'Padding', 'compact');
sets = {'train',     D.Xtrain,     D.ytrain,     'Train'; ...
        'primary',   D.Xprimary,   D.yprimary,   'Primary test'; ...
        'secondary', D.Xsecondary, D.ysecondary, 'Secondary test'};
lims = [100 2500];

for p = 1:nP
    mdl = models.(keys{p});
    ax = nexttile(tl); hold(ax, 'on');
    hasCI = ~isempty(mdl.predictCI);
    for s = 1:3
        yT = 10.^sets{s, 3};
        if hasCI && s > 1
            % 95% prediction interval, back-transformed to cycles
            % (asymmetric in cycles because the model works in log10).
            [yhat, yint] = mdl.predictCI(sets{s, 2});
            yP = 10.^yhat;
            errorbar(ax, yT, yP, yP - 10.^yint(:, 1), 10.^yint(:, 2) - yP, ...
                'LineStyle', 'none', 'Color', 0.5 + 0.5 * S.setColor.(sets{s, 1}), ...   % lighter tint
                'CapSize', 2, 'HandleVisibility', 'off');
        else
            yP = 10.^mdl.predict(sets{s, 2});
        end
        scatter(ax, yT, yP, 18, S.setColor.(sets{s, 1}), S.setMarker.(sets{s, 1}), ...
            'filled', 'MarkerFaceAlpha', 0.8, 'DisplayName', sets{s, 4});
    end
    plot(ax, lims, lims, 'k-', 'HandleVisibility', 'off');
    plot(ax, lims, 1.15 * lims, 'k--', lims, 0.85 * lims, 'k--', 'HandleVisibility', 'off');
    set(ax, 'XScale', 'log', 'YScale', 'log', 'FontSize', S.fontSize);
    set(ax, 'XTick', [200 500 1000 2000], 'YTick', [200 500 1000 2000]);
    xlim(ax, lims); ylim(ax, lims); axis(ax, 'square'); box(ax, 'on');
    xlabel(ax, 'Observed cycle life'); ylabel(ax, 'Predicted cycle life');

    met = regressionMetrics(10.^D.ysecondary, 10.^mdl.predict(D.Xsecondary));
    text(ax, 0.05, 0.92, sprintf('Sec. test: RMSE = %.0f, MAPE = %.1f%%', met.RMSE, met.MAPE), ...
        'Units', 'normalized', 'FontSize', S.fontSize - 1);
    ttl = sprintf('(%c) %s', 'a' + p - 1, mdl.name);
    if hasCI, ttl = [ttl ' (95% PI)']; end %#ok<AGROW>
    if string(keys{p}) == string(bestKey), ttl = [ttl ' - best']; end %#ok<AGROW>
    title(ax, ttl);
    if p == 1, legend(ax, 'Location', 'southeast'); end
end
saveFigure(fig, "Figure3", opts);
end
