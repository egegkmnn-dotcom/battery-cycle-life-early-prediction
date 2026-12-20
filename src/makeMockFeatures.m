function F = makeMockFeatures(N, seed)
%MAKEMOCKFEATURES Synthetic feature table with the SAME format as extractFeatures.
%   F = MAKEMOCKFEATURES(N) returns a 124-row table (41 train / 43 primary /
%   40 secondary) with exactly the columns produced by extractFeatures(cells, N).
%   F = MAKEMOCKFEATURES(N, seed) uses a different random seed.
%
%   PURPOSE: quick code tests without the real data. Switch to real data
%   with opts.dataSource = "auto" | "features" | "raw" in main (this file is
%   used only with opts.dataSource = "mock"). NEVER report numbers from mock data.
%
%   The synthetic target depends mainly on dQ_logVar (as in the real data),
%   and the signal weakens for smaller N, so the horizon study behaves
%   qualitatively like the real one.

if nargin < 2, seed = 42; end
rng(seed);
nTr = 41; nP = 43; nS = 40; n = nTr + nP + nS;
s = min(N / 100, 1);                      % signal strength grows with N

L = 2.9 + 0.25 * randn(n, 1);             % log10(cycle life)
L = min(max(L, log10(150)), log10(2300));
z = (L - mean(L)) / std(L);

r = @(sd) sd * randn(n, 1);
F = table();
F.CellID = (1:n)';
F.Set = categorical([repmat("train", nTr, 1); repmat("primary", nP, 1); ...
                     repmat("secondary", nS, 1)], ["train" "primary" "secondary"]);
% Delta Q(V) group
F.dQ_logVar     = -4.5 - 0.9 * s * z + r(0.25);
F.dQ_logAbsMin  = -2.0 - 0.6 * s * z + r(0.30);
F.dQ_logAbsMean = -2.5 - 0.5 * s * z + r(0.30);
F.dQ_logAbsSkew = -0.3 + r(0.40);
F.dQ_logAbsKurt =  0.4 + 0.1 * z + r(0.30);
F.dQ_logAbs2V   = -2.2 - 0.4 * s * z + r(0.35);
% Capacity fade group
F.Qfit_slope_2toN   = -1e-5 + 2e-6 * z + r(5e-6);
F.Qfit_icpt_2toN    = 1.07 + r(0.01);
F.Qfit_slope_last10 = -2e-5 + 3e-6 * z + r(1e-5);
F.Qfit_icpt_last10  = 1.07 + r(0.01);
F.Q_2         = 1.07 + r(0.01);
F.Q_N         = F.Q_2 - 0.002 + 0.001 * z + r(0.001);
F.Q_maxMinus2 = abs(0.003 + r(0.002));
% Other
F.chargeTime_first5 = 11 - 0.5 * z + r(1.0);
F.IR_2         = 0.017 + r(0.001);
F.IR_min       = 0.016 - 0.0004 * z + r(0.0007);
F.IR_NminusIR2 = -1e-4 - 1e-4 * z + r(2e-4);
F.T_max      = 36 - 0.8 * z + r(1.0);
F.T_min      = 29.5 + r(0.4);
F.T_integral = 3.2e4 * (N / 100) + r(800);
% Target
F.CycleLife = round(10.^L);
F.LogLife   = log10(F.CycleLife);
end
