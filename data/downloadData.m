function cells = downloadData(dataDir)
%DOWNLOADDATA Download (once) and load the curated battery dataset.
%   cells = DOWNLOADDATA(dataDir) returns a 1-by-124 struct array, one
%   element per cell, with two added fields:
%     set        "train", "primary" or "secondary" (41 / 43 / 40 cells,
%                as in Severson et al., Nature Energy 2019)
%     cycle_life first cycle with discharge capacity < 80% of nominal
%                (0.88 Ah); overwrites the dataset's own field
%
%   Data source: Severson, K.A. et al. (2019) Data-driven prediction of
%   battery cycle life before capacity degradation. Nat. Energy 4, 383-391.
%   Curated subset distributed with the MathWorks example "Battery Cycle
%   Life Prediction from Initial Operation Data" (~1.7 GB download).
%
%   Fields of each element (from the MathWorks example):
%     summary.cycle, summary.QDischarge, summary.IR, summary.chargetime
%     cycles(j).t, cycles(j).T, cycles(j).Qdlin, cycles(j).Vdlin

url     = "https://ssd.mathworks.com/supportfiles/predmaint/" + ...
          "batterycyclelifeprediction/v1/batteryDischargeData.zip";
zipFile = fullfile(dataDir, "batteryDischargeData.zip");
matFile = fullfile(dataDir, "batteryDischargeData.mat");

if ~isfile(matFile)
    fprintf('Downloading dataset (~1.7 GB, first run only)...\n');
    websave(zipFile, url);
    unzip(zipFile, dataDir);
    delete(zipFile);                     % keep only the .mat file
end
S = load(matFile, 'trainData', 'valData', 'testData');

% MathWorks naming -> naming used in the paper
trainCells     = prepare(S.trainData, "train");
primaryCells   = prepare(S.valData,   "primary");     % = "primary test"
secondaryCells = prepare(S.testData,  "secondary");   % = "secondary test"
cells = [trainCells(:); primaryCells(:); secondaryCells(:)]';

fprintf('Loaded %d cells (train %d / primary %d / secondary %d).\n', ...
    numel(cells), numel(trainCells), numel(primaryCells), numel(secondaryCells));
end

function c = prepare(c, label)
% Tag the set and (re)compute cycle life = first cycle at which the
% discharge capacity falls below 80 % of nominal (0.88 Ah).
% Why not a simpler rule (checked on all 124 cells):
%  - numel(cycles) + 1 is correct only for cells whose logging stops at
%    0.88 Ah; 43 cells were logged down to ~0.825 Ah (75 %), where it
%    overestimates life by 21-38 cycles.
%  - the dataset's own cycle_life field is wrong for 5 cells (e.g. 1179
%    while Q is still 1.025 Ah at that cycle).
% A 5-cycle moving median suppresses single-cycle logging spikes.
QEOL = 0.80 * 1.1;                           % Ah
for i = 1:numel(c)
    c(i).set = label;
    Q = c(i).summary.QDischarge(:);
    Q(1) = NaN;                              % cycle 1 has Q = 0
    first = find(movmedian(Q, 5, 'omitnan') < QEOL, 1);
    if isempty(first)
        first = numel(c(i).cycles) + 1;      % logging stopped at 80 %
    end
    c(i).cycle_life = first;
end
end
