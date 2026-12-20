function T = timingTable(modelsDef, models, D, opts)
%TIMINGTABLE Computational cost of the models (Appendix Table A1).
%   T = TIMINGTABLE(modelsDef, models, D, opts) lists for every model
%     DefaultFit_s    time to fit the default variant (s)
%     TunedFit_s      time of Bayesian optimisation + final fit (s)
%     Predict_ms      time to predict one test cell (ms, mean over 83 test
%                     cells and 20 repetitions)
%   and writes results/TableA1_Timing.xlsx. Times are wall-clock times on
%   the machine that runs main and are meant for relative comparison only.

keys = fieldnames(models);
Xtest = [D.Xprimary; D.Xsecondary];
nRep = 20;
n = numel(keys);
[defT, tunT, predT] = deal(nan(n, 1));
names = strings(n, 1);
for k = 1:n
    m = models.(keys{k});
    names(k) = m.name;
    defT(k) = modelsDef.(keys{k}).trainTime;
    tunT(k) = m.trainTime;
    m.predict(Xtest);                       % warm-up
    t0 = tic;
    for r = 1:nRep, m.predict(Xtest); end
    predT(k) = 1000 * toc(t0) / (nRep * size(Xtest, 1));
end
T = table(string(keys), names, defT, tunT, predT, 'VariableNames', ...
    {'ModelKey', 'Model', 'DefaultFit_s', 'TunedFit_s', 'Predict_ms'});
disp(T);
writetable(T, fullfile(opts.resultsDir, 'TableA1_Timing.xlsx'));
end
