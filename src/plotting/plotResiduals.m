function plotResiduals(models, D, bestKey, opts)
%PLOTRESIDUALS Figure 4 of the paper: residual diagnostics.
%   PLOTRESIDUALS(models, D, bestKey, opts) draws
%     (a) relative error (%) vs predicted cycle life, best model, all sets
%     (b) normal Q-Q plot of the log10 residuals of the best model
%         (train + both test sets): checks the Gaussian error assumption
%     (c) box plot of the relative error (%) of EVERY model on the test
%         cells (primary + secondary): spread and bias per model
%   Residual = predicted - observed, so positive = over-prediction.

S = projectStyle();
fig = figure('Units', 'centimeters', 'Position', [2 2 S.width2col 7]);
tl = tiledlayout(fig, 1, 3, 'TileSpacing', 'compact', 'Padding', 'compact');
sets = {'train',     D.Xtrain,     D.ytrain,     'Train'; ...
        'primary',   D.Xprimary,   D.yprimary,   'Primary test'; ...
        'secondary', D.Xsecondary, D.ysecondary, 'Secondary test'};
best = models.(bestKey);

% ---- (a) relative error vs predicted --------------------------------------
ax = nexttile(tl); hold(ax, 'on');
resLog = [];
for s = 1:3
    yT = 10.^sets{s, 3};
    yPlog = best.predict(sets{s, 2});
    yP = 10.^yPlog;
    resLog = [resLog; yPlog - sets{s, 3}]; %#ok<AGROW>
    scatter(ax, yP, 100 * (yP - yT) ./ yT, 18, S.setColor.(sets{s, 1}), ...
        S.setMarker.(sets{s, 1}), 'filled', 'MarkerFaceAlpha', 0.8, ...
        'DisplayName', sets{s, 4});
end
yline(ax, 0, 'k-', 'HandleVisibility', 'off');
yline(ax, [-15 15], 'k--', 'HandleVisibility', 'off');
set(ax, 'XScale', 'log', 'XTick', [200 500 1000 2000], 'FontSize', S.fontSize); box(ax, 'on');
xlabel(ax, 'Predicted cycle life'); ylabel(ax, 'Relative error (%)');
legend(ax, 'Location', 'best', 'FontSize', S.fontSize - 2);
title(ax, sprintf('(a) Residuals, %s', best.name));

% ---- (b) Q-Q plot -----------------------------------------------------------
ax = nexttile(tl);
h = qqplot(ax, resLog);
set(h(1), 'Marker', 'o', 'MarkerEdgeColor', S.color.(bestKey), 'MarkerSize', 4);
set(h(2:end), 'Color', [0.3 0.3 0.3]);
set(ax, 'FontSize', S.fontSize); box(ax, 'on');
xlabel(ax, 'Standard normal quantiles'); ylabel(ax, 'Residual, log_{10}(cycles)');
title(ax, '(b) Normal Q-Q plot');

% ---- (c) error distribution of all models on the test cells -------------
ax = nexttile(tl); hold(ax, 'on');
Xte = [D.Xprimary; D.Xsecondary];
yTe = 10.^[D.yprimary; D.ysecondary];
keys = fieldnames(models);
err = []; grp = strings(0, 1);
for m = 1:numel(keys)
    yP = 10.^models.(keys{m}).predict(Xte);
    err = [err; 100 * (yP - yTe) ./ yTe]; %#ok<AGROW>
    grp = [grp; repmat(string(keys{m}), numel(yTe), 1)]; %#ok<AGROW>
end
grp = categorical(grp, string(keys));
boxchart(ax, grp, err, 'MarkerStyle', '.', 'BoxFaceColor', [0.5 0.5 0.5]);
yline(ax, 0, 'k-'); yline(ax, [-15 15], 'k--');
set(ax, 'FontSize', S.fontSize); box(ax, 'on');
ylabel(ax, 'Relative error on test cells (%)');
title(ax, '(c) All models, test sets');

saveFigure(fig, "Figure4", opts);
end
