function T = evaluateModels(models, D, opts)
%EVALUATEMODELS Performance metrics of all models on all data sets.
%   T = EVALUATEMODELS(models, D) returns a long-format table with columns
%   Variant, Set, ModelKey, Model, RMSE, MAE, R2, MAPE. Predictions are
%   made on the log10 scale and converted back to cycles (10.^yhat) BEFORE
%   the metrics are computed, so the numbers are comparable to Severson et al.
%
%   T = EVALUATEMODELS(models, D, opts) additionally adds the row set
%   "Train (CV)": opts.kFold-fold cross-validated predictions on the
%   training set (same partition for every model, rng(opts.seed)).
%
%   Sets: "Train", "Train (CV)", "Primary test",
%   "Primary test (excl. outlier)", "Secondary test".

doCV = nargin >= 3;
setNames = ["Train" "Train (CV)" "Primary test" ...
            "Primary test (excl. outlier)" "Secondary test"];
sets = { "Train",                        D.Xtrain,     D.ytrain;
         "Primary test",                 D.Xprimary,   D.yprimary;
         "Primary test (excl. outlier)", D.Xprimary(~D.outlierPrimary, :), D.yprimary(~D.outlierPrimary);
         "Secondary test",               D.Xsecondary, D.ysecondary };

if doCV
    rng(opts.seed);
    cvp = cvpartition(numel(D.ytrain), 'KFold', opts.kFold);
end

names = fieldnames(models);
rows = {};
for m = 1:numel(names)
    mdl = models.(names{m});
    variant = "Optimized";
    if isfield(mdl, 'variant'), variant = mdl.variant; end
    for s = 1:size(sets, 1)
        met = regressionMetrics(10.^sets{s, 3}, 10.^mdl.predict(sets{s, 2}));
        rows(end+1, :) = {variant, sets{s, 1}, string(names{m}), mdl.name, ...
            met.RMSE, met.MAE, met.R2, met.MAPE}; %#ok<AGROW>
        if s == 1 && doCV
            yCV = mdl.cvPredict(cvp);
            met = regressionMetrics(10.^D.ytrain, 10.^yCV);
            rows(end+1, :) = {variant, "Train (CV)", string(names{m}), mdl.name, ...
                met.RMSE, met.MAE, met.R2, met.MAPE}; %#ok<AGROW>
        end
    end
end
T = cell2table(rows, 'VariableNames', ...
    {'Variant', 'Set', 'ModelKey', 'Model', 'RMSE', 'MAE', 'R2', 'MAPE'});
T.Set = categorical(T.Set, setNames);
T.Variant = categorical(T.Variant, ["Default" "Optimized"]);
T = sortrows(T, {'Variant', 'Set'});   % stable: keeps model order
end
