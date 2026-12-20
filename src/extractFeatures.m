function F = extractFeatures(cells, N)
%EXTRACTFEATURES Early-cycle features for every cell at prediction horizon N.
%   F = EXTRACTFEATURES(cells, N) returns a table with one row per cell.
%   Only data from cycles <= N are used. Features follow Supplementary
%   Table 1 of Severson et al. (2019), generalised from N = 100 to any N.
%
%   Columns:
%     CellID, Set              identifiers (Set: train/primary/secondary)
%     -- Delta Q(V) group: dQ = Q_N(V) - Q_10(V) on the 1000-point grid
%     dQ_logVar, dQ_logAbsMin, dQ_logAbsMean, dQ_logAbsSkew,
%     dQ_logAbsKurt, dQ_logAbs2V
%     -- Capacity fade group
%     Qfit_slope_2toN, Qfit_icpt_2toN      linear fit, cycles 2..N
%     Qfit_slope_last10, Qfit_icpt_last10  linear fit, cycles N-9..N
%     Q_2, Q_N, Q_maxMinus2
%     -- Other
%     chargeTime_first5, IR_2, IR_min, IR_NminusIR2
%     T_max, T_min, T_integral             from within-cycle temperature
%     -- Target
%     CycleLife, LogLife                   LogLife = log10(CycleLife)
%
%   Units: Q in Ah, IR in Ohm, charge time in min, T in degC,
%   T_integral in degC*min, slopes in Ah/cycle. Cycle 1 is never used
%   (its discharge capacity is recorded as 0).
%
%   Data cleaning: single-cycle QDischarge spikes
%   are replaced by the 5-cycle moving median, and time steps > 1 min
%   (unlogged pauses) are skipped in T_integral.
%
%   Requirements: N >= 20 (the last-10 fit and dQ_N-10 need N > 10).
%   Example:
%     cells = downloadData('data');
%     F = extractFeatures(cells, 100);

arguments
    cells struct
    N (1,1) double {mustBeInteger, mustBeGreaterThanOrEqual(N, 20)}
end

nCells = numel(cells);
rows = cell(nCells, 1);

for i = 1:nCells
    c = cells(i);
    % Summary arrays and the cycles struct array are aligned (same index =
    % same cycle; summary.cycle starts at 1) - verified for all 124 cells.
    cyc   = c.summary.cycle(:);
    Qd    = c.summary.QDischarge(:);
    IR    = c.summary.IR(:);
    tChg  = c.summary.chargetime(:);
    life  = double(c.cycle_life);

    % Data cleaning: a few cells contain single-cycle logging spikes in
    % QDischarge (e.g. 2.88 Ah in one cycle of a 1.1 Ah cell). Values that
    % deviate more than 0.05 Ah from the 5-cycle moving median are replaced
    % by that median.
    Qmed = movmedian(Qd, 5);
    spike = abs(Qd - Qmed) > 0.05;
    spike(1) = false;                    % cycle 1 (Q = 0) is never used
    Qd(spike) = Qmed(spike);

    k = @(n) find(cyc == n, 1);          % index of cycle number n
    if isempty(k(N)) || isempty(k(10)) || isempty(k(2))
        error('extractFeatures:missingCycle', ...
            'Cell %d does not contain cycles 2, 10 and %d.', i, N);
    end

    % ---- Delta Q(V) group --------------------------------------------
    QN  = c.cycles(k(N)).Qdlin(:);
    Q10 = c.cycles(k(10)).Qdlin(:);
    dQ  = QN - Q10;                      % voltage grid 3.5 V -> 2.0 V
    r.dQ_logVar     = log10(var(dQ));
    r.dQ_logAbsMin  = log10(abs(min(dQ)));
    r.dQ_logAbsMean = log10(abs(mean(dQ)));
    r.dQ_logAbsSkew = log10(abs(skewness(dQ)));
    r.dQ_logAbsKurt = log10(abs(kurtosis(dQ)));
    r.dQ_logAbs2V   = log10(abs(dQ(end)));   % last grid point = 2.0 V

    % ---- Capacity fade group -----------------------------------------
    idxAll  = k(2):k(N);
    pAll    = polyfit(cyc(idxAll), Qd(idxAll), 1);
    idxLast = k(N-9):k(N);
    pLast   = polyfit(cyc(idxLast), Qd(idxLast), 1);
    r.Qfit_slope_2toN   = pAll(1);
    r.Qfit_icpt_2toN    = pAll(2);
    r.Qfit_slope_last10 = pLast(1);
    r.Qfit_icpt_last10  = pLast(2);
    r.Q_2         = Qd(k(2));
    r.Q_N         = Qd(k(N));
    r.Q_maxMinus2 = max(Qd(idxAll)) - Qd(k(2));

    % ---- Other ---------------------------------------------------------
    % Paper: "average charge time, first 5 cycles". Cycle 1 is often
    % missing/irregular, so the first five cycles from cycle 2 are used.
    r.chargeTime_first5 = mean(tChg(k(2):k(2)+4), 'omitnan');
    r.IR_2         = IR(k(2));
    r.IR_min       = min(IR(idxAll(IR(idxAll) > 0)));   % ignore zero readings
    r.IR_NminusIR2 = IR(k(N)) - IR(k(2));

    % ---- Temperature (within-cycle data: cycles(j).t, cycles(j).T) ----
    % Paper: max and min temperature and the time-integral of temperature
    % over cycles 2..N. Data are logged every 5 s; steps longer than
    % maxGap are unlogged pauses/time-stamp errors and are not integrated.
    maxGap = 1;                          % minutes
    Tmax = -Inf; Tmin = Inf; Tint = 0;
    for j = idxAll
        Tj = c.cycles(j).T(:);
        tj = c.cycles(j).t(:);           % minutes -> T_integral in degC*min
        Tmax = max(Tmax, max(Tj));
        Tmin = min(Tmin, min(Tj));
        dt = diff(tj);
        ok = dt <= maxGap;
        Tmid = (Tj(1:end-1) + Tj(2:end)) / 2;   % trapezoidal rule
        Tint = Tint + sum(dt(ok) .* Tmid(ok));
    end
    r.T_max      = Tmax;
    r.T_min      = Tmin;
    r.T_integral = Tint;

    % ---- Identifiers and target ----------------------------------------
    r.CellID    = i;
    r.Set       = string(c.set);
    r.CycleLife = life;
    r.LogLife   = log10(life);

    rows{i} = r;
end

F = struct2table([rows{:}]');
F.Set = categorical(F.Set, ["train" "primary" "secondary"]);
F = movevars(F, ["CellID" "Set"], 'Before', 1);
end
