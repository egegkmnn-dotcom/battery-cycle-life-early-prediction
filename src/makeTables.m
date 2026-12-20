function makeTables(F, models, metrics, opts)
%MAKETABLES Write Tables 1-4 of the paper to results/*.xlsx.
%   MAKETABLES(F, models, metrics, opts)
%     models   OPTIMISED models from trainModels (opts.tune = true)
%     metrics  evaluateModels output of the default AND optimised models
%              stacked vertically (column Variant = Default / Optimized)
%
%     Table1.xlsx       descriptive statistics of features and target (N = 100)
%     Table2.xlsx       Bayesian optimisation search space per model
%     Table3.xlsx       optimal hyperparameters per model
%     Table4.xlsx       performance metrics, long format (all sets, both variants)
%     Table4_wide.xlsx  compact version for the paper: one row per model and
%                       variant, RMSE / MAPE for CV, primary and secondary test

out = opts.resultsDir;

% ---- Table 1 -----------------------------------------------------------
nonFeature = ["CellID" "Set" "LogLife"];
vars = setdiff(string(F.Properties.VariableNames), nonFeature, 'stable');
A = F{:, vars};
T1 = table(vars', min(A)', max(A)', mean(A)', std(A)', ...
    'VariableNames', {'Feature', 'Min', 'Max', 'Mean', 'Std'});
writetable(T1, fullfile(out, 'Table1.xlsx'));

names = fieldnames(models);

% ---- Table 2: search space ----------------------------------------------
T2 = table();
for m = 1:numel(names)
    sp = models.(names{m}).space;
    if isempty(sp), continue; end
    sp.Model = repmat(string(models.(names{m}).name), height(sp), 1);
    T2 = [T2; movevars(sp, 'Model', 'Before', 1)]; %#ok<AGROW>
end
writetable(T2, fullfile(out, 'Table2.xlsx'));

% ---- Table 3: optimal hyperparameters -----------------------------------
rows = {};
for m = 1:numel(names)
    h = models.(names{m}).hyper;
    if isempty(h), continue; end
    for v = 1:width(h)
        val = h{1, v};
        if iscategorical(val) || isstring(val) || iscell(val)
            val = string(val);
        elseif isnan(val)
            continue      % e.g. Layer_3_Size when NumLayers = 2
        else
            val = string(num2str(val, 4));
        end
        rows(end+1, :) = {models.(names{m}).name, string(h.Properties.VariableNames{v}), val}; %#ok<AGROW>
    end
end
T3 = cell2table(rows, 'VariableNames', {'Model', 'Hyperparameter', 'OptimalValue'});
writetable(T3, fullfile(out, 'Table3.xlsx'));

% ---- Table 4: performance -----------------------------------------------
T4 = metrics(:, {'Variant', 'Set', 'Model', 'RMSE', 'MAE', 'R2', 'MAPE'});
T4.RMSE = round(T4.RMSE); T4.MAE = round(T4.MAE);
T4.R2 = round(T4.R2, 3);  T4.MAPE = round(T4.MAPE, 1);
writetable(T4, fullfile(out, 'Table4.xlsx'));

% Wide version: Model x Variant rows, RMSE/MAPE per set as columns.
keep = ismember(string(T4.Set), ["Train (CV)" "Primary test" "Secondary test"]);
W = T4(keep, {'Variant', 'Model', 'Set', 'RMSE', 'MAPE'});
W.Set = categorical(replace(string(W.Set), [" " "(" ")"], ["_" "" ""]));
W = unstack(W, {'RMSE', 'MAPE'}, 'Set');
writetable(W, fullfile(out, 'Table4_wide.xlsx'));

fprintf('Tables 1-4 written to %s\n', out);
end
