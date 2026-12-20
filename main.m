%% How Many Cycles Are Enough? Explainable Early Prediction of Battery Cycle Life
% Main workflow script for 124 fast-charged LFP/graphite cells. Sections follow
% the accompanying report (Methodology -> Results & Discussion).
%
% Authors : Ege Gökmen, Baran Gayretli, Çağla Cefakar, Tuğçe Serbes
%           Yildiz Technical University, Department of Chemical Engineering
% Course  : AI in Chemical Engineering, 2026-2027 Fall
% License : BSD-3-Clause (see LICENSE)

clear; clc; close all;
tStart = tic;                              % total runtime (README, Appendix A)
rootDir = fileparts(mfilename('fullpath'));
if isempty(rootDir) || ~isfolder(fullfile(rootDir, 'src'))
    rootDir = pwd;                         % fallback for the Live Editor / single sections
end
assert(isfolder(fullfile(rootDir, 'src')), 'main:folder', ...
    'Make the project folder MATLAB''s current folder, then run main again.');
addpath(genpath(fullfile(rootDir, 'src')));
addpath(fullfile(rootDir, 'data'));

% Required toolbox: fail early with a clear message instead of an obscure
% "undefined function fitrgp" halfway through the run.
assert(license('test', 'statistics_toolbox') && ~isempty(ver('stats')), ...
    'main:toolbox', 'Statistics and Machine Learning Toolbox is required.');

opts = struct();
opts.seed        = 42;                    % global random seed
opts.horizons    = [20 30 50 75 100];     % prediction horizons (cycles)
opts.mainHorizon = 100;                   % horizon used for Tables 1-3, Figs 1-3
opts.minFeatures = 3;                     % MI selection keeps at least this many
opts.maxEvals    = 30;                    % Bayesian optimisation evaluations: 5 for test runs, 30 for FINAL results
opts.kFold       = 5;                     % inner cross-validation folds
opts.tune        = true;                  % Bayesian HPO (false = MATLAB defaults)
opts.dataSource  = "auto";                % "auto" | "features" | "raw" | "mock"
% Features removed before anything else (MI, models, all horizons).
% MAIN ANALYSIS (Section 3.1): T_integral is
% excluded, because it separates the two test campaigns rather than
% describing cell-level degradation, and the secondary test cells lie
% below its training range (extrapolation).
% Sensitivity run WITH all 20 features: opts.excludeFeatures = strings(0);
% its results go to results/sensitivity_all_features, so the main results
% are not overwritten.
opts.excludeFeatures = "T_integral";
opts.featureDir  = fullfile(rootDir, 'results', 'features');
if isequal(opts.excludeFeatures, "T_integral")
    opts.resultsDir = fullfile(rootDir, 'results');
elseif isempty(opts.excludeFeatures)
    opts.resultsDir = fullfile(rootDir, 'results', 'sensitivity_all_features');
else
    opts.resultsDir = fullfile(rootDir, 'results', "sensitivity_without_" + strjoin(opts.excludeFeatures, "_"));
end
if ~isfolder(opts.resultsDir), mkdir(opts.resultsDir); end

%% 2.1 Data: load or extract the early-cycle features
% dataSource:
%   "features" saved tables results/features/features_N*.mat,
%              no 2.4 GB download needed
%   "raw"      download the dataset (~1.7 GB) and run extractFeatures
%   "auto"     "features" if a file exists for every horizon, else "raw"
%   "mock"     synthetic data, development only: never report these numbers
if opts.dataSource == "auto"
    haveAll = all(arrayfun(@(N) isfile(fullfile(opts.featureDir, ...
        sprintf('features_N%d.mat', N))), opts.horizons));
    if haveAll, opts.dataSource = "features"; else, opts.dataSource = "raw"; end
end
switch opts.dataSource
    case "features"
        featureFcn = @(N) loadFeatures(opts.featureDir, N);
    case "raw"
        cells = downloadData(fullfile(rootDir, 'data'));   % ~2.4 GB on first run
        featureFcn = @(N) extractFeatures(cells, N);
        dqFile = fullfile(opts.featureDir, 'deltaQ_N100.mat');   % Figure 1 (c, d)
        if ~isfile(dqFile)
            if ~isfolder(opts.featureDir), mkdir(opts.featureDir); end
            Q = extractDeltaQCurves(cells, 100);
            save(dqFile, 'Q');
        end
    case "mock"
        warning('Using MOCK data: do not report these numbers.');
        featureFcn = @(N) makeMockFeatures(N);
    otherwise
        error('main:dataSource', 'Unknown opts.dataSource "%s".', opts.dataSource);
end
fprintf('Data source: %s\n', opts.dataSource);
candidateFcn = featureFcn;                 % all 20 candidate features (EDA, Figure 2)
if ~isempty(opts.excludeFeatures)
    baseFcn = featureFcn;
    featureFcn = @(N) removevars(baseFcn(N), cellstr(opts.excludeFeatures));
    fprintf('Features excluded: %s  -> results in %s\n', ...
        strjoin(opts.excludeFeatures, ', '), opts.resultsDir);
end
F = featureFcn(opts.mainHorizon);
head(F)
plotDatasetOverview(F, opts);              % Figure 1: target distribution and Delta Q(V)

%% 2.3 Validation: fixed train / primary test / secondary test split
D = splitData(F);

%% 3.1 Data preprocessing: Pearson correlation and Mutual Information
% MI with 4 equal-frequency bins; features are kept when their MI exceeds
% the 95th percentile of a 500-fold permutation null (see computeMI).
[selected, mi, miThr] = selectByMI(D, opts);
fprintf('Selected features (%d of %d), MI threshold %.3f nats:\n', ...
    nnz(selected), numel(selected), miThr);
disp(D.featureNames(selected)');
D = applyFeatureSelection(D, selected);

% Figure 2 shows ALL candidate features, including the excluded ones,
% because Section 3.1 uses it to explain why T_integral was excluded.
% computeMI uses its own random stream, so this extra call does not change
% any later result.
Fall = candidateFcn(opts.mainHorizon);
[selAll, miAll, thrAll] = selectByMI(splitData(Fall), opts);
plotFigure1(Fall, miAll, selAll, thrAll, opts);   % saved as Figure2 (a,b) + Figure2c pairplot

%% 2.2 / 2.4 Model training: MATLAB defaults and Bayesian optimisation
optsDef = opts; optsDef.tune = false;
modelsDef = trainModels(D, optsDef);       % 8 models, default settings (baseline)
models    = trainModels(D, opts);          % 8 models, tuned on train only (5-fold CV)
timing    = timingTable(modelsDef, models, D, opts);   % Appendix Table A1

%% 3.2 Model comparison: Tables 3-4 (default vs optimised, CV and test)
metrics = [evaluateModels(modelsDef, D, opts); evaluateModels(models, D, opts)];
disp(metrics);
bestName = selectBestModel(metrics);       % lowest 5-fold CV MAPE: test sets unused
fprintf('Best model: %s\n', bestName);

%% 3.3 Diagnostics: parity plot (Figure 3) and residuals (Figure 4)
plotFigure2(models, D, bestName, opts);    % saved as Figure3
plotResiduals(models, D, bestName, opts);  % saved as Figure4

%% 3.4 Explainability: SHAP and permutation-based global importance (Figure 5)
expl = explainModel(models.(bestName), D, opts);
plotFigure3(expl, D, opts);                % saved as Figure5

%% 2.1 / 2.4 / 3.2 Tables 1-4
makeTables(F, models, metrics, opts);
% Trained N = 100 models, so the analysis can be revisited without retraining.
save(fullfile(opts.resultsDir, 'models_N100.mat'), 'models', 'modelsDef', 'metrics', ...
    'D', 'F', 'bestName', 'selected', 'mi', 'miThr', 'expl', 'opts');

%% 3.5 Prediction-horizon study (Figure 6)
% Re-runs the full pipeline (features -> split -> MI -> training ->
% evaluation -> importance) independently for every horizon.
horizon = runHorizonStudy(featureFcn, bestName, opts);
plotFigure4(horizon, opts);                % saved as Figure6
save(fullfile(opts.resultsDir, 'horizon.mat'), 'horizon');

% Short- vs long-lived classification from the regression predictions
% (threshold 550 cycles as in Severson et al., 2019): Table 6
classes = classifyByLife(horizon, 550, opts);
fprintf('Total runtime: %.1f min\n', toc(tStart) / 60);

%% Reproducibility information
v = ver('stats');
fprintf('MATLAB %s, %s %s\n', version, v.Name, v.Version);
