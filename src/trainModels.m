function models = trainModels(D, opts)
%TRAINMODELS Train all regression models on the training set.
%   models = TRAINMODELS(D, opts) returns a struct with one field per
%   model, ordered from simple to complex:
%     MLR, ElasticNet, Tree, SVR, RF, LSBoost, GPR, ANN
%   Each field is a struct:
%     .name        display name used in tables and figures
%     .variant     "Default" or "Optimized"
%     .mdl         fitted model object (or coefficients for ElasticNet)
%     .predict     function handle: yhatLog = predict(X)  (log10 scale)
%     .predictCI   function handle: [yhatLog, intLog] = predictCI(X) with a
%                  95% prediction interval (n-by-2), or [] if the model
%                  has none (only GPR provides one)
%     .cvPredict   function handle: yhatLogCV = cvPredict(cvp), k-fold
%                  cross-validated predictions on D.Xtrain for a
%                  cvpartition cvp (the hyperparameters are kept fixed)
%     .hyper       1-row table of optimal hyperparameters ([] if none)
%     .space       table of the Bayesian search space (Table 2), [] if none
%     .trainTime   wall-clock time (s) of tuning + final fit (Table A1)
%
%   opts.tune = true  (default): hyperparameters are tuned ONLY on D.Xtrain
%                     with opts.kFold-fold CV and Bayesian optimisation
%                     (opts.maxEvals evaluations, expected-improvement-plus).
%   opts.tune = false : every model is fitted with MATLAB's default
%                     settings (baseline for the "default vs optimised"
%                     comparison in Table 4).
%   The test sets are never touched here.
%
%   Search ranges are MATLAB's defaults, except where noted below
%   (SVR, GPR).

if ~isfield(opts, 'tune'), opts.tune = true; end
X = D.Xtrain;
y = D.ytrain;
if opts.tune, variant = "Optimized"; else, variant = "Default"; end

hpo = struct('Optimizer', 'bayesopt', ...
             'MaxObjectiveEvaluations', opts.maxEvals, ...
             'KFold', opts.kFold, ...
             'AcquisitionFunctionName', 'expected-improvement-plus', ...
             'ShowPlots', false, 'Verbose', 0);

% ---- 1. Multiple linear regression (course baseline, no hyperparameters)
t0 = tic;
mdl = fitlm(X, y);
tMLR = toc(t0);
models.MLR = pack("MLR", variant, mdl, @(Xn) predict(mdl, Xn), ...
    @(cvp) cvManual(X, y, cvp, @(Xa, ya) linPredictor(fitlm(Xa, ya))));
models.MLR.trainTime = tMLR;

% ---- 2. Elastic net (reproduction of Severson et al.) -------------------
% Tuned: grid over alpha, lambda by k-fold CV. Default: alpha = 0.5,
% lambda by k-fold CV (lasso needs a lambda, so CV is the only sensible
% default).
rng(opts.seed);
if opts.tune, alphas = [0.1 0.25 0.5 0.75 0.9 1]; else, alphas = 0.5; end
t0 = tic;
best = struct('mse', Inf);
for a = alphas
    [B, FI] = lasso(X, y, 'Alpha', a, 'CV', opts.kFold);
    if FI.MSE(FI.IndexMinMSE) < best.mse
        best.mse = FI.MSE(FI.IndexMinMSE);
        best.alpha = a;
        best.lambda = FI.Lambda(FI.IndexMinMSE);
        best.w = B(:, FI.IndexMinMSE);
        best.b0 = FI.Intercept(FI.IndexMinMSE);
    end
end
en = best;
tEN = toc(t0);
enFit = @(Xa, ya) enPredictor(Xa, ya, en.alpha, en.lambda);
models.ElasticNet = pack("Elastic Net", variant, en, @(Xn) Xn * en.w + en.b0, ...
    @(cvp) cvManual(X, y, cvp, enFit), ...
    table(en.alpha, en.lambda, 'VariableNames', {'Alpha', 'Lambda'}));
models.ElasticNet.trainTime = tEN;
if opts.tune
    models.ElasticNet.space = table("Alpha", "{" + strjoin(string(alphas), ", ") + "}", ...
        "grid", "none", 'VariableNames', {'Hyperparameter', 'Range', 'Type', 'Transform'});
    models.ElasticNet.space(2, :) = {"Lambda", "100-value path (lasso default)", ...
        "k-fold CV", "log"};
end

% ---- 3-8. Models with Bayesian optimisation ------------------------------
% SVR: the target is log10(cycle life), spanning only ~2.2-3.4 (train SD
% ~0.2). MATLAB's default Epsilon range goes up to ~100*IQR(y)/1.349, an
% epsilon-tube wider than the whole target range: every training point then
% lies inside the tube and the SVR predicts a constant (seen in early runs,
% the same ~35% MAPE at every horizon). Ranges are therefore set on the
% scale of the z-scored X and the log10 target.
%
% GPR: in early runs the GPR interpolated the training set (train RMSE
% ~0.4 cycles) because the noise SD Sigma could shrink to ~1e-4. Sigma
% (log10 units) is kept >= 0.02, i.e. roughly +/-5% in cycles, both in the
% search range and in fitrgp's own marginal-likelihood fit
% (SigmaLowerBound). 0.02 is a modelling choice: state it in Section 2.4.
% The search starts slightly above the bound: fitrgp may reject an
% initial Sigma equal to SigmaLowerBound.
sigmaMin = 0.02;
gprArgs = {'SigmaLowerBound', sigmaMin, 'Standardize', false};   % X already z-scored
%
% ANN: with MATLAB's default space (up to 3 layers x 300 neurons, L2
% penalty Lambda down to ~1e-7) the tuned network interpolated the 41
% training cells (train RMSE ~0.001 log10 units, real-data test run of
% 11 Dec). The network is therefore limited to <= 2 hidden layers of
% <= 20 neurons and Lambda >= 1e-3. State this in Section 2.4.

% {key, display name, fitting function, fixed name-value args, tuned vars,
%  range overrides {name, [lo hi]; ...}}
specs = {
 'Tree',    "Decision Tree",     'fitrtree',     {}, ...
            {'MinLeafSize', 'MaxNumSplits'}, {};
 'SVR',     "SVR",               'fitrsvm',      {'KernelFunction', 'gaussian'}, ...
            {'BoxConstraint', 'KernelScale', 'Epsilon'}, ...
            {'BoxConstraint', [1e-2 1e2]; 'KernelScale', [1e-1 1e2]; ...
             'Epsilon', [1e-3 0.5 * std(y)]};
 'RF',      "Random Forest",     'fitrensemble', {'Method', 'Bag'}, ...
            {'NumLearningCycles', 'MinLeafSize', 'NumVariablesToSample'}, {};
 'LSBoost', "Gradient Boosting", 'fitrensemble', {'Method', 'LSBoost'}, ...
            {'NumLearningCycles', 'LearnRate', 'MinLeafSize', 'MaxNumSplits'}, {};
 'GPR',     "GPR",               'fitrgp',       gprArgs, ...
            {'KernelFunction', 'KernelScale', 'Sigma'}, ...
            {'Sigma', [1.1 * sigmaMin max(0.1, std(y))]};
 'ANN',     "Neural Network",    'fitrnet',      {}, ...
            {'Activations', 'Lambda', 'NumLayers', 'Layer_1_Size', 'Layer_2_Size'}, ...
            {'NumLayers', [1 2]; 'Layer_1_Size', [1 20]; 'Layer_2_Size', [1 20]; ...
             'Lambda', [1e-3 1e2]}};

for k = 1:size(specs, 1)
    [key, name, fcnName, fixedArgs, tuned, ranges] = specs{k, :};
    fitFcn = str2func(fcnName);
    rng(opts.seed);
    t0 = tic;
    if opts.tune
        vars = searchSpace(fcnName, X, y, tuned, ranges);
        mdl = fitFcn(X, y, fixedArgs{:}, 'OptimizeHyperparameters', vars, ...
            'HyperparameterOptimizationOptions', hpo);
        % The returned model is trained at bestPoint(results) (default
        % criterion), NOT necessarily at results.XAtMinObjective.
        hyper = bestPoint(mdl.HyperparameterOptimizationResults);
        space = spaceTable(vars);
    else
        mdl = fitFcn(X, y, fixedArgs{:});
        hyper = []; space = [];
    end
    tFit = toc(t0);
    % crossval refits the model on each fold with the SAME hyperparameters.
    models.(key) = pack(name, variant, mdl, @(Xn) predict(mdl, Xn), ...
        @(cvp) kfoldPredict(crossval(mdl, 'CVPartition', cvp)), hyper, space);
    models.(key).trainTime = tFit;
end

% GPR also returns a 95% prediction interval (on the log10 scale).
g = models.GPR.mdl;
models.GPR.predictCI = @(Xn) gprCI(g, Xn);

% ---- Sanity checks (printed, never silent) -----------------------------
checkFit(models, X, y);
end

% ======================================================================
function m = pack(name, variant, mdl, predictFcn, cvFcn, hyper, space)
if nargin < 6, hyper = []; end
if nargin < 7, space = []; end
m = struct('name', name, 'variant', variant, 'mdl', mdl, ...
    'predict', predictFcn, 'predictCI', [], 'cvPredict', cvFcn, ...
    'hyper', hyper, 'space', space, 'trainTime', NaN);
end

function vars = searchSpace(fcnName, X, y, tuned, ranges)
% MATLAB's default search space of fcnName with only the 'tuned' variables
% switched on and the ranges in 'ranges' overridden (reported in Table 2).
if fcnName == "fitrensemble"
    % 'Method' itself is not optimised: the value in the fixed args is used.
    vars = hyperparameters(fcnName, X, y, 'Tree');
else
    vars = hyperparameters(fcnName, X, y);
end
names = {vars.Name};
missing = setdiff(tuned, names);
if ~isempty(missing)
    error('trainModels:unknownHyper', '%s has no hyperparameter(s): %s', ...
        fcnName, strjoin(missing, ', '));
end
for i = 1:numel(vars)
    vars(i).Optimize = ismember(names{i}, tuned);
end
for r = 1:size(ranges, 1)
    vars(strcmp(names, ranges{r, 1})).Range = ranges{r, 2};
end
end

function T = spaceTable(vars)
% Table 2 rows: name, range, type, transform of the optimised variables.
vars = vars([vars.Optimize]);
n = numel(vars);
Range = strings(n, 1);
for i = 1:n
    r = vars(i).Range;
    if iscell(r)
        Range(i) = "{" + strjoin(string(r), ", ") + "}";
    else
        Range(i) = sprintf("[%.3g, %.3g]", r(1), r(2));
    end
end
T = table(string({vars.Name})', Range, string({vars.Type})', ...
    string({vars.Transform})', ...
    'VariableNames', {'Hyperparameter', 'Range', 'Type', 'Transform'});
end

function yCV = cvManual(X, y, cvp, fitFcn)
% k-fold CV for models without a crossval method (MLR, Elastic Net).
yCV = nan(size(y));
for f = 1:cvp.NumTestSets
    tr = training(cvp, f); te = test(cvp, f);
    p = fitFcn(X(tr, :), y(tr));
    yCV(te) = p(X(te, :));
end
end

function p = linPredictor(mdl)
p = @(Xn) predict(mdl, Xn);
end

function p = enPredictor(X, y, alpha, lambda)
[B, FI] = lasso(X, y, 'Alpha', alpha, 'Lambda', lambda);
p = @(Xn) Xn * B + FI.Intercept;
end

function [yhat, yint] = gprCI(mdl, Xn)
[yhat, ~, yint] = predict(mdl, Xn, 'Alpha', 0.05);
end

function checkFit(models, X, y)
% Warn about the two failure modes seen in early runs:
%  - near-constant prediction (SVR): SD of fitted values << SD of y
%  - interpolation (GPR, MLR): train RMSE ~ 0 in log10 units
names = fieldnames(models);
for k = 1:numel(names)
    m = models.(names{k});
    yhat = m.predict(X);
    rmseLog = sqrt(mean((yhat - y).^2));
    if std(yhat) < 0.1 * std(y)
        warning('trainModels:constant', ...
            '%s (%s) predicts an almost constant value (SD of fit %.3g vs SD of y %.3g).', ...
            m.name, m.variant, std(yhat), std(y));
    end
    if rmseLog < 0.005
        warning('trainModels:interpolates', ...
            '%s (%s) fits the training set almost exactly (RMSE %.2g log10 units): overfitting.', ...
            m.name, m.variant, rmseLog);
    end
end
end
