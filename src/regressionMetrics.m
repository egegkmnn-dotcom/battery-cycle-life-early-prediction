function met = regressionMetrics(yTrue, yPred)
%REGRESSIONMETRICS RMSE, MAE, R^2 and MAPE (all in the units of yTrue).
%   met = REGRESSIONMETRICS(yTrue, yPred). MAPE (%) equals the "average
%   percentage error" reported by Severson et al. (2019).

yTrue = yTrue(:); yPred = yPred(:);
err = yPred - yTrue;
met.RMSE = sqrt(mean(err.^2));
met.MAE  = mean(abs(err));
met.R2   = 1 - sum(err.^2) / sum((yTrue - mean(yTrue)).^2);
met.MAPE = 100 * mean(abs(err) ./ yTrue);
end
