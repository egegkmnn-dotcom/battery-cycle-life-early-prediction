function key = selectBestModel(metrics)
%SELECTBESTMODEL Key of the optimised model with the lowest CV MAPE.
%   key = SELECTBESTMODEL(metrics) where metrics comes from
%   evaluateModels(models, D, opts).
%
%   The model is chosen on the cross-validated TRAINING error ("Train (CV)"),
%   so neither test set is used for model selection: the primary and the
%   independent secondary batch stay truly unseen (no selection bias).
%   If no CV rows exist (evaluateModels called without opts), it falls back
%   to the secondary test set and warns.

isOpt = true(height(metrics), 1);
if ismember('Variant', metrics.Properties.VariableNames)
    isOpt = metrics.Variant == "Optimized";
end
S = metrics(isOpt & metrics.Set == "Train (CV)", :);
if isempty(S)
    warning('selectBestModel:noCV', ...
        'No CV metrics found: selecting on the secondary test set (selection bias).');
    S = metrics(isOpt & metrics.Set == "Secondary test", :);
end
[~, i] = min(S.MAPE);
key = char(S.ModelKey(i));
end
