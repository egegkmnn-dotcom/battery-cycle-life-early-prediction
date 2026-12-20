function E = explainModel(model, D, opts)
%EXPLAINMODEL SHAP values and permutation-based global importance.
%   E = EXPLAINMODEL(model, D, opts) explains one model from trainModels.
%   Output struct:
%     E.featureNames   1-by-p
%     E.shap           nQuery-by-p SHAP values (log10 cycle-life units),
%                      one row per secondary-test cell
%     E.Xquery         the (standardised) query points used
%     E.importance     1-by-p mean increase in test MSE when a feature is
%                      permuted (global importance)
%     E.importanceCI   1-by-p half-width of the 95% confidence interval
%
%   About SAGE: MATLAB has no built-in SAGE implementation. Global
%   importance is estimated by permutation-based loss attribution, an
%   approximation of SAGE. Say so explicitly in Section 2 of the report.

rng(opts.seed);
f = model.predict;
Xq = D.Xsecondary;
p = size(Xq, 2);

% ---- Local SHAP values (one query point at a time: works on R2021a+) ---
% Use the fitted model object when there is one; Elastic Net is stored as
% coefficients, so it is explained through its prediction function handle.
% NOTE: if your MATLAB version complains about the function handle, refit
% Elastic Net with fitrlinear and pass that object instead.
if isobject(model.mdl)
    explainer = shapley(model.mdl, D.Xtrain);
else
    explainer = shapley(f, D.Xtrain);
end
shap = zeros(size(Xq, 1), p);
for i = 1:size(Xq, 1)
    e = fit(explainer, Xq(i, :));
    shap(i, :) = e.ShapleyValues.ShapleyValue(:)';
end

% ---- Global permutation importance on the secondary test set ----------
nRep = 30;
y = D.ysecondary;
baseMSE = mean((f(Xq) - y).^2);
inc = zeros(nRep, p);
for j = 1:p
    for r = 1:nRep
        Xp = Xq;
        Xp(:, j) = Xp(randperm(size(Xp, 1)), j);
        inc(r, j) = mean((f(Xp) - y).^2) - baseMSE;
    end
end

E.featureNames = D.featureNames;
E.shap         = shap;
E.Xquery       = Xq;
E.importance   = mean(inc, 1);
E.importanceCI = 1.96 * std(inc, 0, 1) / sqrt(nRep);
E.modelName    = model.name;
end
