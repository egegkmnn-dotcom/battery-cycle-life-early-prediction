function saveFigure(fig, name, opts)
%SAVEFIGURE Export a figure as 300-dpi PNG and vector PDF into results/.
%   SAVEFIGURE(fig, 'Figure1', opts)
%
%   Always exports in the LIGHT theme on a white background. Since R2025a
%   figures follow the desktop theme, and with a dark desktop they were
%   exported black. theme() does not exist before R2025a,
%   so it is called only where available; older releases are light anyway.

S = projectStyle();
if ~isMATLABReleaseOlderThan("R2025a")
    theme(fig, "light");
end
set(fig, 'Color', 'w');
set(findall(fig, '-property', 'FontName'), 'FontName', S.font);
drawnow;
exportgraphics(fig, fullfile(opts.resultsDir, name + ".png"), ...
    'Resolution', S.dpi, 'BackgroundColor', 'white');
exportgraphics(fig, fullfile(opts.resultsDir, name + ".pdf"), ...
    'ContentType', 'vector', 'BackgroundColor', 'white');
end
