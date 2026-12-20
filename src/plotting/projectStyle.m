function S = projectStyle()
%PROJECTSTYLE Shared figure style: one font, one colour per model.
%   S = PROJECTSTYLE() returns a struct used by every plotFigure* function
%   so that all figures in the paper look consistent.

S.font      = 'Arial';
S.fontSize  = 9;
S.width1col = 8.5;    % cm, single column
S.width2col = 17;     % cm, full width
S.dpi       = 300;

% One fixed colour per model, used in EVERY figure.
S.color.MLR        = [0.50 0.50 0.50];
S.color.ElasticNet = [0.00 0.45 0.74];
S.color.Tree       = [0.47 0.67 0.19];
S.color.SVR        = [0.49 0.18 0.56];
S.color.RF         = [0.85 0.33 0.10];
S.color.GPR        = [0.93 0.69 0.13];
S.color.LSBoost    = [0.64 0.08 0.18];
S.color.ANN        = [0.30 0.75 0.93];

% Data-set colours and markers (Figures 1 and 3).
S.setColor  = struct('train', [0.65 0.65 0.65], ...
                     'primary', [0.00 0.45 0.74], ...
                     'secondary', [0.85 0.33 0.10]);
S.setMarker = struct('train', 'o', 'primary', 's', 'secondary', '^');

% Diverging colormap for correlations (blue - white - red).
n = 128;
b = [linspace(0.13,1,n)' linspace(0.40,1,n)' linspace(0.67,1,n)'];
r = [linspace(1,0.70,n)' linspace(1,0.09,n)' linspace(1,0.17,n)'];
S.divergingMap = [b; r];
end
