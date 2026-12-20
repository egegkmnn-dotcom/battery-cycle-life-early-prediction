function D = splitData(F)
%SPLITDATA Split the feature table into the fixed train / test sets.
%   D = SPLITDATA(F) uses the 'Set' column of F (41 train / 43 primary /
%   40 secondary cells, as in Severson et al.) and returns a struct with:
%     D.featureNames            1-by-p string array
%     D.Xtrain, D.Xprimary, D.Xsecondary   standardised predictor matrices
%     D.ytrain, D.yprimary, D.ysecondary   log10(cycle life)
%     D.mu, D.sigma             standardisation parameters (TRAIN ONLY)
%     D.outlierPrimary          logical mask of the anomalous short-lived
%                               cell in the primary test set
%
%   Leakage rule: standardisation is fitted on the training set only and
%   then applied unchanged to both test sets.

nonFeature = ["CellID" "Set" "CycleLife" "LogLife"];
names = string(F.Properties.VariableNames);
D.featureNames = setdiff(names, nonFeature, 'stable');

isTr = F.Set == "train";
isP  = F.Set == "primary";
isS  = F.Set == "secondary";

Xtr = F{isTr, D.featureNames};
[Xtr, D.mu, D.sigma] = normalize(Xtr, 'zscore');
scale = @(X) (X - D.mu) ./ D.sigma;

D.Xtrain     = Xtr;
D.Xprimary   = scale(F{isP, D.featureNames});
D.Xsecondary = scale(F{isS, D.featureNames});
D.ytrain     = F.LogLife(isTr);
D.yprimary   = F.LogLife(isP);
D.ysecondary = F.LogLife(isS);

% Paper: one primary-test cell reaches 80% SOH unusually fast; results
% are reported with and without it.
[~, iMin] = min(F.CycleLife(isP));
D.outlierPrimary = false(nnz(isP), 1);
D.outlierPrimary(iMin) = true;
end
