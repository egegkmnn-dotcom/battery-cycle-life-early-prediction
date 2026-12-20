function D = applyFeatureSelection(D, keep)
%APPLYFEATURESELECTION Keep only the selected predictor columns in D.
%   D = APPLYFEATURESELECTION(D, keep) where keep is a logical 1-by-p mask
%   (e.g. from Mutual Information on the training set).

D.featureNames = D.featureNames(keep);
D.Xtrain       = D.Xtrain(:, keep);
D.Xprimary     = D.Xprimary(:, keep);
D.Xsecondary   = D.Xsecondary(:, keep);
D.mu           = D.mu(keep);
D.sigma        = D.sigma(keep);
end
