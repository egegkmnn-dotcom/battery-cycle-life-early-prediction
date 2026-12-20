function F = loadFeatures(featureDir, N)
%LOADFEATURES Load a saved feature table results/features/features_N<N>.mat.
%   F = LOADFEATURES(featureDir, N) returns the table F created with
%   extractFeatures(cells, N), so the whole pipeline runs without
%   downloading the 2.4 GB raw dataset.
%
%   Guards against tables with a different cycle-life definition: the
%   shortest cell must live 148 cycles.

f = fullfile(featureDir, sprintf('features_N%d.mat', N));
if ~isfile(f)
    error('loadFeatures:missing', ...
        'Feature file not found: %s\nSet opts.dataSource = "raw".', f);
end
S = load(f, 'F');
F = S.F;
if min(F.CycleLife) ~= 148
    error('loadFeatures:outdated', ...
        ['%s looks outdated (shortest cycle life %d, expected 148).\n' ...
         'Re-create it with extractFeatures.'], f, min(F.CycleLife));
end
end
