# How Many Cycles Are Enough? Explainable Early Prediction of Cycle Life in 124 Fast-Charged LFP/Graphite Batteries

MATLAB code that predicts how many charge/discharge cycles a lithium-ion cell will last, using only its
first 20, 30, 50, 75 or 100 cycles. It compares eight regression models on the 124 LFP/graphite cells of
Severson et al. (2019) and explains the selected model with SHAP values and permutation importance.

**Main finding:** with fewer than 50 cycles, every model has an error (MAPE) of about 25% or more on the
secondary test set. The best models reach about 16% with 50 cycles and about 13% with 100 cycles.

![Prediction error and feature importance versus number of cycles](results/Figure6.png)

## Quick start

1. Download or clone this repository and make it MATLAB's current folder.
2. Run:

   ```matlab
   main
   ```

No dataset download is needed: the extracted feature tables are included in `results/features/`.
Figures and tables are written to `results/` and **replace the published ones**.

- A full run (`opts.maxEvals = 30`) took about 9 min on an Intel Core i7-9750H with 16 GB RAM.
- For a quick test, set `opts.maxEvals = 5` near the top of `main.m`.
- `main_live.mlx` is the same workflow as a Live Script.

To start from the raw measurements instead, set `opts.dataSource = "raw"` in `main.m`. This downloads the
curated MathWorks copy of the dataset (about 1.7 GB zip, 2.4 GB on disk) and extracts the features again.

## Requirements

- MATLAB R2025b or R2026b (tested)
- Statistics and Machine Learning Toolbox

## What the code does

1. **Features:** extracts 20 candidate features (discharge curve ΔQ(V), capacity fade, charge time, internal
   resistance, temperature) from the first N cycles. The temperature integral is excluded from the models
   because it separates test campaigns rather than describing cell ageing.
2. **Split:** uses the original 41 training / 43 primary test / 40 secondary test cells.
3. **Feature selection:** keeps features whose mutual information with cycle life beats a permutation test.
4. **Models:** multiple linear regression, elastic net, decision tree, support vector regression, random
   forest, gradient boosting, Gaussian process regression (GPR) and a neural network. All except the linear
   regression are tuned with 5-fold cross-validation on the training cells only.
5. **Evaluation:** RMSE, MAE, R² and MAPE in cycles. The model is selected by cross-validation error, so the
   test sets play no part in the choice.
6. **Explanation and horizon study:** SHAP and permutation importance, repeated for every N.

## Results at N = 100 (secondary test set)

| Model | RMSE (cycles) | MAPE (%) | R² |
|---|---|---|---|
| Elastic net | 223 | 13.0 | 0.46 |
| Gradient boosting | 179 | 12.9 | 0.66 |
| GPR (selected by cross-validation) | 207 | 12.8 | 0.54 |
| Severson et al. (2019), "discharge" model | 173 | 8.6 | – |

The models here do not beat the original study; the contribution is the comparison across prediction
horizons under one tuning procedure. All results are in `results/Table4.xlsx` and
`results/HorizonMetrics.xlsx`.

![Actual versus predicted cycle life](results/Figure3.png)

**Reproducibility:** the published numbers come from R2025b. In R2026b, linear regression, elastic net,
decision tree, SVR and GPR gave identical results, but the tuning of random forest, gradient boosting and
the neural network reached different hyperparameters, which changed their secondary-test MAPE by about
1 to 5 percentage points.

## Files

| Path | Content |
|---|---|
| `main.m`, `main_live.mlx` | Complete workflow |
| `data/` | Dataset download and inspection functions |
| `src/extractFeatures.m` | Features for any horizon N ≥ 20 |
| `src/splitData.m`, `src/selectByMI.m`, `src/computeMI.m` | Split, scaling and feature selection |
| `src/trainModels.m`, `src/evaluateModels.m`, `src/selectBestModel.m` | Training, metrics and model selection |
| `src/explainModel.m`, `src/runHorizonStudy.m` | Explainability and horizon study |
| `src/classifyByLife.m` | Short- versus long-lived classification (550 cycles) |
| `src/makeTables.m`, `src/timingTable.m`, `src/plotting/` | Tables and figures |
| `src/makeMockFeatures.m` | Synthetic data for code tests only |
| `results/` | Published figures, tables and feature tables |

Figures: 1 dataset overview · 2 and 2c correlation, mutual information and pair plot · 3 actual versus
predicted · 4 residuals · 5 SHAP and permutation importance · 6 horizon study.

## Data source and changes

K. A. Severson et al., "Data-driven prediction of battery cycle life before capacity degradation",
*Nature Energy* **4**, 383–391 (2019). https://doi.org/10.1038/s41560-019-0356-8

The original data are released at https://data.matr.io/1 under
[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). The raw data are not included here. The files in
`results/features/` are derived from them: we cleaned logging errors, recomputed cycle life (first cycle
below 0.88 Ah) and calculated the features and ΔQ(V) curves. These derived files are shared under CC BY 4.0.

The download uses the curated copy from the MathWorks example "Battery Cycle Life Prediction from Initial
Operation Data".

## Authors

[Ege Gökmen](https://github.com/egegkmnn-dotcom), [Çağla Cefakar](https://github.com/cefakarcagla), [Baran Gayretli](https://github.com/bgyretli), [Tuğçe Serbes](https://github.com/tugceserbes)
Department of Chemical Engineering, Yildiz Technical University, Istanbul
Project for the course "AI in Chemical Engineering", 2026–2027 Fall

## License

The code is released under the BSD 3-Clause License (see `LICENSE`).
