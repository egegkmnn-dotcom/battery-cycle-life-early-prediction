function H = runHorizonStudy(featureFcn, bestKey, opts)
%RUNHORIZONSTUDY Repeat the full pipeline for every prediction horizon.
%   H = RUNHORIZONSTUDY(featureFcn, bestKey, opts) loops over opts.horizons.
%   featureFcn is a handle N -> feature table, e.g.
%     @(N) extractFeatures(cells, N)   (real data)
%     @(N) makeMockFeatures(N)         (synthetic data for development)
%   For each N the pipeline is rebuilt from scratch (features -> split ->
%   MI selection on train -> training with Bayesian optimisation ->
%   evaluation -> global importance of model bestKey).
%
%   Output struct:
%     H.metrics      long table: N, Set, Model, RMSE, MAE, R2, MAPE
%     H.importance   p_all-by-nH matrix of normalised importance of
%                    model bestKey (NaN where a feature was not selected)
%     H.featureNames 1-by-p_all names (before selection)
%
%   Runtime: ~5 x the single-horizon run. Use opts.maxEvals = 10 while
%   debugging, 30 for the final results.

nH = numel(opts.horizons);
H.metrics = table();
H.predictions = table();
for h = 1:nH
    N = opts.horizons(h);
    fprintf('\n=== Horizon N = %d cycles (%d/%d) ===\n', N, h, nH);

    F = featureFcn(N);
    D = splitData(F);
    if h == 1
        H.featureNames = D.featureNames;
        H.importance = nan(numel(D.featureNames), nH);
    end

    keep = selectByMI(D, opts);            % same rule as in main
    fprintf('  %d of %d features selected by MI\n', nnz(keep), numel(keep));
    D = applyFeatureSelection(D, keep);

    models = trainModels(D, opts);
    M = evaluateModels(models, D);
    M.N = repmat(N, height(M), 1);
    H.metrics = [H.metrics; M]; %#ok<AGROW>
    H.predictions = [H.predictions; testPredictions(models, D, N)]; %#ok<AGROW>

    E = explainModel(models.(bestKey), D, opts);
    imp = max(E.importance, 0);
    H.importance(keep, h) = imp / max(sum(imp), eps);   % normalise to 1
end
H.metrics = movevars(H.metrics, 'N', 'Before', 1);
H.horizons = opts.horizons;
writetable(H.metrics, fullfile(opts.resultsDir, 'HorizonMetrics.xlsx'));
end

function P = testPredictions(models, D, N)
% Per-cell test predictions in cycles (used by classifyByLife).
names = fieldnames(models);
sets = {"Primary test", D.Xprimary, D.yprimary; "Secondary test", D.Xsecondary, D.ysecondary};
P = table();
for m = 1:numel(names)
    for s = 1:size(sets, 1)
        n = numel(sets{s, 3});
        P = [P; table(repmat(N, n, 1), repmat(string(names{m}), n, 1), ...
            repmat(sets{s, 1}, n, 1), (1:n)', 10.^sets{s, 3}, ...
            10.^models.(names{m}).predict(sets{s, 2}), ...
            'VariableNames', {'N', 'ModelKey', 'Set', 'Cell', 'Observed', 'Predicted'})]; %#ok<AGROW>
    end
end
end
