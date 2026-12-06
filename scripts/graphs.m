%% graphs.m
% Full & Final IEEE 9-Bus Load Flow Analytics & LinkedIn Visual Exporter
%   1. Base-Case Load Flow (Simulink power_loadflow + Newton-Raphson)
%   2. Solver Benchmark (Newton-Raphson vs. Gauss-Seidel alpha=1.0 & 1.4)
%   3. Full N-1 Single-Line Outage Contingency Sweep (All six 230 kV lines)
%   4. Exports CSV/MAT tables into ../results/ and four 300-DPI PNGs into ../figures/

function graphs()
    close all;

    %% 1. Resolve Project Directories
    thisFile = mfilename('fullpath');
    if isempty(thisFile)
        projRoot = pwd;
    else
        scriptsDir = fileparts(thisFile);
        [~, leaf] = fileparts(scriptsDir);
        if strcmpi(leaf, 'scripts')
            projRoot = fileparts(scriptsDir);
        else
            projRoot = scriptsDir;
        end
    end

    figDir = fullfile(projRoot, 'figures');
    resDir = fullfile(projRoot, 'results');
    modDir = fullfile(projRoot, 'models');
    if ~isfolder(figDir), mkdir(figDir); end
    if ~isfolder(resDir), mkdir(resDir); end

    mdlName = 'IEEE9_Bus_Simulink_Clean';
    slxPath = fullfile(modDir, [mdlName '.slx']);

    %% 2. Solve Base Case, NR vs. GS Benchmark & N-1 Line Outage Sweep
    [busTable, branchTable, meta, nrInfo, gs10Info, gs14Info] = run_base_and_benchmarks(mdlName, slxPath);
    [n1Table, n1VoltMatrix] = run_n1_contingency_sweep(meta.PlossTotal);

    % Print Summary to Command Window
    fprintf('\n==================== IEEE 9-BUS BASE CASE ====================\n');
    disp(busTable);
    fprintf('Total Generation : %.2f MW  |  %.2f Mvar\n', meta.PgenTotal, meta.QgenTotal);
    fprintf('Total Load       : %.2f MW  |  %.2f Mvar\n', meta.PloadTotal, meta.QloadTotal);
    fprintf('Active Loss      : %.2f MW (%.2f%% of generation)\n', meta.PlossTotal, meta.LossPct);
    fprintf('Convergence (1e-3): NR = %d iters | GS(a=1.0) = %d iters | GS(a=1.4) = %d iters\n', ...
        nrInfo.iters, gs10Info.iters, gs14Info.iters);

    fprintf('\n============== N-1 LINE OUTAGE CONTINGENCY SWEEP ==============\n');
    disp(n1Table);

    % Export Tables & Workspace into results/
    writetable(busTable,    fullfile(resDir, 'IEEE9_BaseCase_Bus_Results.csv'));
    writetable(branchTable, fullfile(resDir, 'IEEE9_BaseCase_Branch_Results.csv'));
    writetable(n1Table,     fullfile(resDir, 'IEEE9_N1_Contingency_Results.csv'));
    save(fullfile(resDir, 'IEEE9_LoadFlow_Workspace.mat'), ...
        'busTable', 'branchTable', 'meta', 'nrInfo', 'gs10Info', 'gs14Info', 'n1Table', 'n1VoltMatrix');

    %% 3. LinkedIn Executive Color Palette
    C.bg     = [0.98 0.99 1.00];
    C.card   = [1.00 1.00 1.00];
    C.navy   = [0.06 0.16 0.31];
    C.blue   = [0.04 0.40 0.76];
    C.teal   = [0.00 0.62 0.55];
    C.amber  = [0.90 0.52 0.08];
    C.coral  = [0.85 0.25 0.25];
    C.purple = [0.49 0.24 0.68];
    C.gray   = [0.42 0.46 0.52];
    C.grid   = [0.88 0.90 0.93];
    C.band   = [0.88 0.96 0.92];

    %% 4. FIGURE 1: Base-Case 2x2 LinkedIn Dashboard
    fig1 = figure('Color', C.bg, 'Units', 'pixels', 'Position', [50, 40, 1440, 860]);
    tl1 = tiledlayout(fig1, 2, 2, 'TileSpacing', 'compact', 'Padding', 'loose');
    title(tl1, 'IEEE 9-Bus Power System — Steady-State Load Flow Dashboard', ...
        'FontSize', 19, 'FontWeight', 'bold', 'Color', C.navy);
    subtitle(tl1, sprintf('WSCC 3-Machine Benchmark (60 Hz, 100 MVA)  |  Gen: %.2f MW  |  Load: %.2f MW  |  Loss: %.2f MW (%.2f%%)', ...
        meta.PgenTotal, meta.PloadTotal, meta.PlossTotal, meta.LossPct), ...
        'FontSize', 11.5, 'Color', C.gray);

    % Panel 1A: Bus Voltage Magnitude Profile
    ax1 = nexttile(tl1, 1); hold(ax1, 'on');
    fill(ax1, [0.3 9.7 9.7 0.3], [0.95 0.95 1.05 1.05], C.band, ...
        'EdgeColor', 'none', 'FaceAlpha', 0.55);
    bColors = zeros(9,3);
    for i = 1:9
        if strcmp(busTable.Type{i}, 'Slack'), bColors(i,:) = C.navy;
        elseif strcmp(busTable.Type{i}, 'PV'), bColors(i,:) = C.teal;
        else, bColors(i,:) = C.blue;
        end
    end
    b1 = bar(ax1, 1:9, busTable.V_pu, 0.58, 'FaceColor', 'flat', 'EdgeColor', 'none');
    b1.CData = bColors;
    yline(ax1, 1.05, '--', 'Color', C.coral, 'LineWidth', 1.2);
    yline(ax1, 0.95, '--', 'Color', C.coral, 'LineWidth', 1.2);
    yline(ax1, 1.00, ':',  'Color', C.gray,  'LineWidth', 1.0);
    for i = 1:9
        text(ax1, i, busTable.V_pu(i) + 0.004, sprintf('%.3f', busTable.V_pu(i)), ...
            'HorizontalAlignment', 'center', 'FontSize', 9, 'FontWeight', 'bold', 'Color', C.navy);
    end
    ylim(ax1, [0.92 1.08]); xlim(ax1, [0.4 9.6]);
    xticks(ax1, 1:9); xticklabels(ax1, compose('B%d', 1:9));
    ylabel(ax1, 'Voltage Magnitude (p.u.)', 'FontWeight', 'bold');
    title(ax1, '1. Bus Voltage Profile (Navy: Slack | Teal: PV | Blue: PQ)', ...
        'FontSize', 12, 'FontWeight', 'bold', 'Color', C.navy);
    style_axes(ax1, C);

    % Panel 1B: Bus Phase Angles
    ax2 = nexttile(tl1, 2); hold(ax2, 'on');
    yline(ax2, 0, '-', 'Color', C.gray, 'LineWidth', 1.0);
    plot(ax2, 1:9, busTable.Angle_deg, '-o', 'Color', C.blue, 'LineWidth', 2.2, ...
        'MarkerSize', 8, 'MarkerFaceColor', C.amber, 'MarkerEdgeColor', C.navy);
    for i = 1:9
        off = 0.85; if busTable.Angle_deg(i) < 0, off = -1.05; end
        text(ax2, i, busTable.Angle_deg(i) + off, sprintf('%.2f°', busTable.Angle_deg(i)), ...
            'HorizontalAlignment', 'center', 'FontSize', 9, 'FontWeight', 'bold', 'Color', C.navy);
    end
    ylim(ax2, [min(busTable.Angle_deg)-3, max(busTable.Angle_deg)+3]);
    xlim(ax2, [0.4 9.6]); xticks(ax2, 1:9); xticklabels(ax2, compose('B%d', 1:9));
    ylabel(ax2, 'Phase Angle (degrees)', 'FontWeight', 'bold');
    title(ax2, '2. Bus Voltage Phase Angle Distribution', ...
        'FontSize', 12, 'FontWeight', 'bold', 'Color', C.navy);
    style_axes(ax2, C);

    % Panel 1C: Active Power Dispatch vs Load
    ax3 = nexttile(tl1, 3);
    activeIdx = [1 2 3 5 6 8];
    labelsC   = {'B1 (G1)', 'B2 (G2)', 'B3 (G3)', 'B5 (Ld A)', 'B6 (Ld B)', 'B8 (Ld C)'};
    P_bar     = [busTable.Pgen_MW(activeIdx), busTable.Pload_MW(activeIdx)];
    b3 = bar(ax3, P_bar, 'grouped', 'BarWidth', 0.78, 'EdgeColor', 'none');
    b3(1).FaceColor = C.teal; b3(2).FaceColor = C.amber;
    for s = 1:2
        for j = 1:numel(b3(s).YEndPoints)
            if b3(s).YEndPoints(j) > 0.1
                text(ax3, b3(s).XEndPoints(j), b3(s).YEndPoints(j) + 4, ...
                    sprintf('%.1f', b3(s).YEndPoints(j)), ...
                    'HorizontalAlignment', 'center', 'FontSize', 8.5, 'FontWeight', 'bold', 'Color', C.navy);
            end
        end
    end
    xticks(ax3, 1:numel(activeIdx)); xticklabels(ax3, labelsC);
    ylim(ax3, [0, max(P_bar(:))*1.18]);
    ylabel(ax3, 'Active Power (MW)', 'FontWeight', 'bold');
    legend(ax3, {'Generation (MW)', 'Load Demand (MW)'}, 'Location', 'northeast', 'Box', 'off');
    title(ax3, '3. Active Power Dispatch vs. Load Demand', ...
        'FontSize', 12, 'FontWeight', 'bold', 'Color', C.navy);
    style_axes(ax3, C);

    % Panel 1D: 230 kV Transmission Line Loading & Active Losses
    ax4 = nexttile(tl1, 4);
    lnTbl = branchTable(startsWith(branchTable.Branch, 'Line'), :);
    [~, sIdx] = sort(lnTbl.Pflow_MW, 'ascend');
    lnTbl = lnTbl(sIdx, :);
    barh(ax4, 1:height(lnTbl), lnTbl.Pflow_MW, 0.58, 'FaceColor', C.blue, 'EdgeColor', 'none');
    yticks(ax4, 1:height(lnTbl)); yticklabels(ax4, lnTbl.Branch);
    xlim(ax4, [0, max(lnTbl.Pflow_MW)*1.38]);
    xlabel(ax4, 'Active Power Flow (MW)', 'FontWeight', 'bold');
    title(ax4, '4. 230 kV Line Loading & Active Power Losses', ...
        'FontSize', 12, 'FontWeight', 'bold', 'Color', C.navy);
    for i = 1:height(lnTbl)
        text(ax4, lnTbl.Pflow_MW(i) + 1.5, i, ...
            sprintf('%.1f MW (Loss: %.2f MW)', lnTbl.Pflow_MW(i), lnTbl.Ploss_MW(i)), ...
            'VerticalAlignment', 'middle', 'FontSize', 8.8, 'FontWeight', 'bold', 'Color', C.navy);
    end
    style_axes(ax4, C);
    save_high_dpi(fig1, fullfile(figDir, '01_IEEE9_BaseCase_Dashboard.png'));

    %% 5. FIGURE 2: Newton-Raphson vs. Gauss-Seidel Convergence Benchmark
    fig2 = figure('Color', C.bg, 'Units', 'pixels', 'Position', [80, 90, 1360, 560]);
    tl2 = tiledlayout(fig2, 1, 2, 'TileSpacing', 'compact', 'Padding', 'loose');
    title(tl2, 'Solver Benchmark — Newton-Raphson vs. Gauss-Seidel (IEEE 9-Bus)', ...
        'FontSize', 18, 'FontWeight', 'bold', 'Color', C.navy);
    subtitle(tl2, 'Identical Flat Start (|V| = 1.0 pu, Angle = 0 deg)  |  Convergence Tolerance = 1e-3 pu', ...
        'FontSize', 11, 'Color', C.gray);

    % Panel 2A: Log-Scale Convergence Race
    ax21 = nexttile(tl2, 1); hold(ax21, 'on');
    semilogy(ax21, 0:numel(nrInfo.errHist)-1,   nrInfo.errHist,   '-o', 'Color', C.blue,  'LineWidth', 2.4, 'MarkerSize', 7, 'MarkerFaceColor', C.blue);
    semilogy(ax21, 0:numel(gs10Info.errHist)-1, gs10Info.errHist, '-s', 'Color', C.coral, 'LineWidth', 1.8, 'MarkerSize', 4);
    semilogy(ax21, 0:numel(gs14Info.errHist)-1, gs14Info.errHist, '--^','Color', C.teal,  'LineWidth', 1.8, 'MarkerSize', 4);
    yline(ax21, 1e-3, '--', 'Color', C.navy, 'LineWidth', 1.3);
    text(ax21, numel(gs10Info.errHist)*0.95, 1.4e-3, 'Tolerance = 1e-3 pu', ...
        'HorizontalAlignment', 'right', 'FontWeight', 'bold', 'Color', C.navy, 'FontSize', 9.5);
    set(ax21, 'YScale', 'log');
    xlabel(ax21, 'Iteration Number', 'FontWeight', 'bold');
    ylabel(ax21, 'Max Power Mismatch (p.u.)', 'FontWeight', 'bold');
    title(ax21, '1. Quadratic (NR) vs. Linear (GS) Convergence', 'FontSize', 12, 'FontWeight', 'bold', 'Color', C.navy);
    legend(ax21, {sprintf('Newton-Raphson (%d iters)', nrInfo.iters), ...
                  sprintf('Gauss-Seidel \\alpha=1.0 (%d iters)', gs10Info.iters), ...
                  sprintf('Gauss-Seidel \\alpha=1.4 (%d iters)', gs14Info.iters)}, ...
                  'Location', 'northeast', 'Box', 'off');
    style_axes(ax21, C); grid(ax21, 'on');

    % Panel 2B: Converged Solution Agreement Check
    ax22 = nexttile(tl2, 2); hold(ax22, 'on');
    bCmp = bar(ax22, 1:9, [abs(nrInfo.Vc), abs(gs10Info.Vc)], 'grouped', 'BarWidth', 0.78, 'EdgeColor', 'none');
    bCmp(1).FaceColor = C.blue; bCmp(2).FaceColor = C.amber;
    yline(ax22, 1.05, '--', 'Color', C.coral, 'LineWidth', 1.1);
    yline(ax22, 0.95, '--', 'Color', C.coral, 'LineWidth', 1.1);
    ylim(ax22, [0.93 1.07]); xlim(ax22, [0.4 9.6]);
    xticks(ax22, 1:9); xticklabels(ax22, compose('B%d', 1:9));
    ylabel(ax22, 'Voltage Magnitude (p.u.)', 'FontWeight', 'bold');
    title(ax22, sprintf('2. Converged |V| Agreement (Max Diff = %.4f pu)', max(abs(abs(nrInfo.Vc)-abs(gs10Info.Vc)))), ...
        'FontSize', 12, 'FontWeight', 'bold', 'Color', C.navy);
    legend(ax22, {'Newton-Raphson', 'Gauss-Seidel (\alpha=1.0)'}, 'Location', 'southwest', 'Box', 'off');
    style_axes(ax22, C);
    save_high_dpi(fig2, fullfile(figDir, '02_IEEE9_NR_vs_GS_Convergence.png'));

    %% 6. FIGURE 3: N-1 Line Outage Contingency Analysis (2x2 LinkedIn Feature Chart)
    fig3 = figure('Color', C.bg, 'Units', 'pixels', 'Position', [70, 35, 1480, 900]);
    tl3 = tiledlayout(fig3, 2, 2, 'TileSpacing', 'compact', 'Padding', 'loose');
    [~, worstVIdx] = min(n1Table.Min_V_pu);
    [~, worstLIdx] = max(n1Table.Ploss_MW);

    title(tl3, 'IEEE 9-Bus N-1 Line Outage Contingency Analysis (230 kV Ring)', ...
        'FontSize', 19, 'FontWeight', 'bold', 'Color', C.navy);
    subtitle(tl3, sprintf('Worst Voltage Drop: %s Out (%.4f pu at Bus %d)  |  Highest Loss Surge: %s Out (%.2f MW, +%.0f%% vs. Base)', ...
        n1Table.Outage{worstVIdx}, n1Table.Min_V_pu(worstVIdx), n1Table.Worst_Bus(worstVIdx), ...
        n1Table.Outage{worstLIdx}, n1Table.Ploss_MW(worstLIdx), ...
        100*(n1Table.Ploss_MW(worstLIdx)-meta.PlossTotal)/meta.PlossTotal), ...
        'FontSize', 11.5, 'Color', C.gray);

    outLabels = ['Base Case'; n1Table.Outage];
    minVAll   = [min(busTable.V_pu); n1Table.Min_V_pu];
    lossAll   = [meta.PlossTotal;    n1Table.Ploss_MW];

    % Panel 3A: Minimum Bus Voltage Under Each N-1 Line Trip
    ax31 = nexttile(tl3, 1); hold(ax31, 'on');
    fill(ax31, [0.3 7.7 7.7 0.3], [0.80 0.80 0.95 0.95], [1.00 0.90 0.90], ...
        'EdgeColor', 'none', 'FaceAlpha', 0.55);
    vCols = zeros(7, 3);
    vCols(1,:) = C.navy;
    for i = 2:7
        if minVAll(i) < 0.95, vCols(i,:) = C.coral;
        else, vCols(i,:) = C.teal;
        end
    end
    b31 = bar(ax31, 1:7, minVAll, 0.58, 'FaceColor', 'flat', 'EdgeColor', 'none');
    b31.CData = vCols;
    yline(ax31, 0.95, '--', 'Color', C.coral, 'LineWidth', 1.4);
    text(ax31, 7.55, 0.955, '0.95 pu Limit', 'HorizontalAlignment', 'right', ...
        'FontSize', 9, 'FontWeight', 'bold', 'Color', C.coral);
    for i = 1:7
        lbl = sprintf('%.3f', minVAll(i));
        if i > 1, lbl = sprintf('%.3f\n(B%d)', minVAll(i), n1Table.Worst_Bus(i-1)); end
        text(ax31, i, minVAll(i) + 0.006, lbl, 'HorizontalAlignment', 'center', ...
            'VerticalAlignment', 'bottom', 'FontSize', 8.5, 'FontWeight', 'bold', 'Color', C.navy);
    end
    ylim(ax31, [0.80 1.05]); xlim(ax31, [0.4 7.6]);
    xticks(ax31, 1:7); xticklabels(ax31, outLabels); xtickangle(ax31, 15);
    ylabel(ax31, 'Minimum System Voltage (p.u.)', 'FontWeight', 'bold');
    title(ax31, '1. Minimum Bus Voltage (Red = Undervoltage Violation < 0.95 pu)', ...
        'FontSize', 11.8, 'FontWeight', 'bold', 'Color', C.navy);
    style_axes(ax31, C);

    % Panel 3B: System Active Power Loss Surge Under Each N-1 Outage
    ax32 = nexttile(tl3, 2); hold(ax32, 'on');
    lCols = repmat(C.blue, 7, 1);
    lCols(1,:) = C.navy;
    lCols(worstLIdx+1, :) = C.amber;
    b32 = bar(ax32, 1:7, lossAll, 0.58, 'FaceColor', 'flat', 'EdgeColor', 'none');
    b32.CData = lCols;
    yline(ax32, meta.PlossTotal, ':', 'Color', C.gray, 'LineWidth', 1.2);
    for i = 1:7
        if i == 1
            txt = sprintf('%.2f MW', lossAll(i));
        else
            txt = sprintf('%.2f MW\n(+%.1f)', lossAll(i), lossAll(i) - meta.PlossTotal);
        end
        text(ax32, i, lossAll(i) + 0.35, txt, 'HorizontalAlignment', 'center', ...
            'VerticalAlignment', 'bottom', 'FontSize', 8.5, 'FontWeight', 'bold', 'Color', C.navy);
    end
    ylim(ax32, [0, max(lossAll)*1.24]); xlim(ax32, [0.4 7.6]);
    xticks(ax32, 1:7); xticklabels(ax32, outLabels); xtickangle(ax32, 15);
    ylabel(ax32, 'Total Active Power Loss (MW)', 'FontWeight', 'bold');
    title(ax32, '2. Total System Active Losses (Base vs. Single-Line Outages)', ...
        'FontSize', 11.8, 'FontWeight', 'bold', 'Color', C.navy);
    style_axes(ax32, C);

    % Panel 3C: Voltage Profile Comparison (Base vs Top 3 Critical Outages)
    ax33 = nexttile(tl3, 3); hold(ax33, 'on');
    fill(ax33, [0.5 9.5 9.5 0.5], [0.95 0.95 1.05 1.05], C.band, ...
        'EdgeColor', 'none', 'FaceAlpha', 0.45);
    plot(ax33, 1:9, busTable.V_pu,     '-o',  'Color', C.navy,   'LineWidth', 2.4, 'MarkerFaceColor', C.navy, 'MarkerSize', 6);
    plot(ax33, 1:9, n1VoltMatrix(1,:), '-s',  'Color', C.coral,  'LineWidth', 2.2, 'MarkerFaceColor', C.coral,'MarkerSize', 6);
    plot(ax33, 1:9, n1VoltMatrix(3,:), '--^', 'Color', C.amber,  'LineWidth', 2.0, 'MarkerFaceColor', C.amber,'MarkerSize', 6);
    plot(ax33, 1:9, n1VoltMatrix(2,:), ':d',  'Color', C.purple, 'LineWidth', 2.0, 'MarkerFaceColor', C.purple,'MarkerSize', 6);
    yline(ax33, 0.95, '--', 'Color', C.coral, 'LineWidth', 1.2);
    xlim(ax33, [0.8 9.2]); ylim(ax33, [0.82 1.06]);
    xticks(ax33, 1:9); xticklabels(ax33, compose('B%d', 1:9));
    ylabel(ax33, 'Bus Voltage Magnitude (p.u.)', 'FontWeight', 'bold');
    title(ax33, '3. Voltage Sag Across Buses (Critical N-1 Outages)', ...
        'FontSize', 11.8, 'FontWeight', 'bold', 'Color', C.navy);
    legend(ax33, {'Safe Band (0.95-1.05)', 'Base Case', 'Out: Line 4-5 (Min 0.839)', ...
                  'Out: Line 5-7 (Min 0.938)', 'Out: Line 4-6 (Min 0.942)'}, ...
                  'Location', 'southwest', 'FontSize', 8.5, 'Box', 'off');
    style_axes(ax33, C);

    % Panel 3D: Full Bus Voltage Heatmap Across All 6 Outages
    ax34 = nexttile(tl3, 4);
    imagesc(ax34, n1VoltMatrix);
    % Custom Red-Amber-White-Teal colormap centered around 0.95-1.02 pu
    cmap = [linspace(0.84, 0.99, 32)', linspace(0.24, 0.93, 32)', linspace(0.24, 0.80, 32)';
            linspace(0.99, 0.08, 32)', linspace(0.93, 0.62, 32)', linspace(0.80, 0.56, 32)'];
    colormap(ax34, cmap);
    caxis(ax34, [0.84 1.04]);
    cb = colorbar(ax34); cb.Label.String = 'Voltage (p.u.)'; cb.Label.FontWeight = 'bold';
    xticks(ax34, 1:9); xticklabels(ax34, compose('B%d', 1:9));
    yticks(ax34, 1:6); yticklabels(ax34, n1Table.Outage);
    title(ax34, '4. N-1 Security Heatmap (All 6 Outages x 9 Buses)', ...
        'FontSize', 11.8, 'FontWeight', 'bold', 'Color', C.navy);
    for r = 1:6
        for c = 1:9
            val = n1VoltMatrix(r, c);
            tCol = C.navy; if val < 0.90, tCol = [1 1 1]; end
            text(ax34, c, r, sprintf('%.3f', val), 'HorizontalAlignment', 'center', ...
                'FontSize', 8.5, 'FontWeight', 'bold', 'Color', tCol);
        end
    end
    set(ax34, 'FontSize', 9.5, 'XColor', C.navy, 'YColor', C.navy, 'Box', 'on', 'LineWidth', 1);

    save_high_dpi(fig3, fullfile(figDir, '03_IEEE9_N1_Contingency_Analysis.png'));

    %% 7. FIGURE 4: LinkedIn Executive Summary Table (Base Case + N-1 Highlights)
    fig4 = figure('Color', C.card, 'Units', 'pixels', 'Position', [100, 70, 1320, 760]);
    axT = axes(fig4, 'Position', [0.03, 0.03, 0.94, 0.94]);
    axis(axT, 'off'); xlim(axT, [0 1]); ylim(axT, [0 1]); hold(axT, 'on');

    % Header Banner
    rectangle(axT, 'Position', [0.00, 0.87, 1.00, 0.13], 'FaceColor', C.navy, 'EdgeColor', 'none');
    text(axT, 0.025, 0.950, 'IEEE 9-BUS SYSTEM — LOAD FLOW & N-1 SECURITY SUMMARY TABLE', ...
        'Color', 'w', 'FontSize', 17.5, 'FontWeight', 'bold');
    text(axT, 0.025, 0.898, sprintf('Base: 100 MVA, 60 Hz  •  NR: %d iters vs. GS: %d iters  •  Source: %s', ...
        nrInfo.iters, gs10Info.iters, meta.Source), ...
        'Color', [0.80 0.88 0.98], 'FontSize', 10.5);

    headers = {'Bus', 'Type', 'Vbase (kV)', '|V| (p.u.)', 'Angle (deg)', ...
               'Pgen (MW)', 'Qgen (Mvar)', 'Pload (MW)', 'Qload (Mvar)', 'Base Status'};
    colX    = [0.04, 0.13, 0.24, 0.35, 0.46, 0.57, 0.68, 0.78, 0.88, 0.96];

    rectangle(axT, 'Position', [0.00, 0.785, 1.00, 0.070], 'FaceColor', [0.90 0.94 0.98], 'EdgeColor', 'none');
    for c = 1:numel(headers)
        text(axT, colX(c), 0.820, headers{c}, 'HorizontalAlignment', 'center', ...
            'FontSize', 10.2, 'FontWeight', 'bold', 'Color', C.navy);
    end

    rowTop = 0.785; rowH = 0.063;
    for r = 1:9
        yBot = rowTop - r*rowH; yMid = yBot + rowH/2;
        if mod(r, 2) == 0
            rectangle(axT, 'Position', [0.00, yBot, 1.00, rowH], ...
                'FaceColor', [0.97 0.98 0.995], 'EdgeColor', 'none');
        end
        line(axT, [0 1], [yBot yBot], 'Color', C.grid, 'LineWidth', 0.8);

        statusOK = busTable.V_pu(r) >= 0.95 && busTable.V_pu(r) <= 1.05;
        statusTxt = 'OK'; statusCol = C.teal;
        if ~statusOK, statusTxt = 'ALERT'; statusCol = C.coral; end

        rowVals = {
            sprintf('Bus %d', busTable.Bus(r)), busTable.Type{r}, ...
            sprintf('%.1f', busTable.Vbase_kV(r)), sprintf('%.4f', busTable.V_pu(r)), ...
            sprintf('%.2f°', busTable.Angle_deg(r)), sprintf('%.2f', busTable.Pgen_MW(r)), ...
            sprintf('%.2f', busTable.Qgen_Mvar(r)), sprintf('%.2f', busTable.Pload_MW(r)), ...
            sprintf('%.2f', busTable.Qload_Mvar(r)), statusTxt
        };
        for c = 1:numel(rowVals)
            txtCol = C.navy; fw = 'normal';
            if c == 1 || c == 4, fw = 'bold'; end
            if c == 10, txtCol = statusCol; fw = 'bold'; end
            if c == 2 && strcmp(rowVals{c}, 'Slack'), txtCol = C.blue; fw = 'bold'; end
            if c == 2 && strcmp(rowVals{c}, 'PV'),    txtCol = C.teal; fw = 'bold'; end
            text(axT, colX(c), yMid, rowVals{c}, 'HorizontalAlignment', 'center', ...
                'FontSize', 10.2, 'FontWeight', fw, 'Color', txtCol);
        end
    end

    % Base-Case Totals Strip
    rectangle(axT, 'Position', [0.00, 0.115, 1.00, 0.075], 'FaceColor', [0.92 0.96 1.00], ...
        'EdgeColor', C.blue, 'LineWidth', 1.1);
    text(axT, 0.025, 0.152, ...
        sprintf('BASE CASE TOTALS   |   Pgen: %.2f MW   •   Qgen: %.2f Mvar   •   Pload: %.2f MW   •   Qload: %.2f Mvar   •   Active Loss: %.2f MW (%.2f%%)', ...
        meta.PgenTotal, meta.QgenTotal, meta.PloadTotal, meta.QloadTotal, meta.PlossTotal, meta.LossPct), ...
        'FontSize', 10.2, 'FontWeight', 'bold', 'Color', C.navy);

    % N-1 Contingency Alert Callout Strip
    nViol = sum(n1Table.Min_V_pu < 0.95);
    rectangle(axT, 'Position', [0.00, 0.020, 1.00, 0.078], 'FaceColor', [1.00 0.94 0.93], ...
        'EdgeColor', C.coral, 'LineWidth', 1.1);
    text(axT, 0.025, 0.059, ...
        sprintf('N-1 CONTINGENCY ALERT (%d/6 LINES VIOLATE 0.95 pu)   |   Worst Voltage: %s Out (%.4f pu @ B%d)   •   Max Loss: %s Out (%.2f MW)', ...
        nViol, n1Table.Outage{worstVIdx}, n1Table.Min_V_pu(worstVIdx), n1Table.Worst_Bus(worstVIdx), ...
        n1Table.Outage{worstLIdx}, n1Table.Ploss_MW(worstLIdx)), ...
        'FontSize', 10.2, 'FontWeight', 'bold', 'Color', C.coral);

    save_high_dpi(fig4, fullfile(figDir, '04_IEEE9_Executive_Table.png'));

    fprintf('\nExported 4 LinkedIn-ready PNGs into: %s\n', figDir);
    fprintf('Exported 3 CSVs + 1 MAT file into : %s\n', resDir);
end

%% ===================== CORE SOLVER & N-1 ENGINE =====================

function [brData, brNames, bType, Vbase, Vinit, Pgen0, Pload0, Qload0] = get_case9_wscc()
    % Standard WSCC / IEEE 9-Bus Data (100 MVA Base, 60 Hz)
    brData = [
        1, 4, 0.0000, 0.0576, 0.000;
        2, 7, 0.0000, 0.0625, 0.000;
        3, 9, 0.0000, 0.0586, 0.000;
        4, 5, 0.0100, 0.0850, 0.176;
        4, 6, 0.0170, 0.0920, 0.158;
        5, 7, 0.0320, 0.1610, 0.306;
        6, 9, 0.0390, 0.1700, 0.358;
        7, 8, 0.0085, 0.0720, 0.149;
        8, 9, 0.0119, 0.1008, 0.209;
    ];
    brNames = {'Xfmr 1-4'; 'Xfmr 2-7'; 'Xfmr 3-9'; ...
               'Line 4-5'; 'Line 4-6'; 'Line 5-7'; ...
               'Line 6-9'; 'Line 7-8'; 'Line 8-9'};
    bType  = [1; 2; 2; 3; 3; 3; 3; 3; 3]; % 1=Slack, 2=PV, 3=PQ
    Vbase  = [16.5; 18.0; 13.8; 230; 230; 230; 230; 230; 230];
    Vinit  = [1.04; 1.025; 1.025; 1; 1; 1; 1; 1; 1];
    Pgen0  = [0; 163; 85; 0; 0; 0; 0; 0; 0] / 100;
    Pload0 = [0; 0; 0; 0; 125; 90; 0; 100; 0] / 100;
    Qload0 = [0; 0; 0; 0; 50;  30; 0; 35;  0] / 100;
end

function [busTable, branchTable, meta, nrInfo, gs10Info, gs14Info] = run_base_and_benchmarks(mdlName, slxPath)
    [brData, brNames, bType, Vbase, Vinit, Pgen0, Pload0, Qload0] = get_case9_wscc();
    Sbase = 100;

    % Solve Base Case (strict tol = 1e-8 for tables & branch flows)
    [Vc_ref, Pgen, Qgen, Pflow, Ploss] = solve_nr_core(brData, bType, Vinit, Pgen0, Pload0, Qload0, 1e-8, 30);

    % Benchmark Solvers at Paper 1 tolerance (1e-3 pu) from identical flat start
    nrInfo   = solve_nr_bench(brData, bType, Vinit, Pgen0, Pload0, Qload0, 1e-3, 100);
    gs10Info = solve_gs_bench(brData, bType, Vinit, Pgen0, Pload0, Qload0, 1e-3, 500, 1.0);
    gs14Info = solve_gs_bench(brData, bType, Vinit, Pgen0, Pload0, Qload0, 1e-3, 500, 1.4);

    typeLabels = {'Slack';'PV';'PV';'PQ';'PQ';'PQ';'PQ';'PQ';'PQ'};
    busTable = table((1:9)', typeLabels, Vbase, abs(Vc_ref), rad2deg(angle(Vc_ref)), ...
        Pgen, Qgen, Pload0*Sbase, Qload0*Sbase, ...
        'VariableNames', {'Bus','Type','Vbase_kV','V_pu','Angle_deg', ...
                          'Pgen_MW','Qgen_Mvar','Pload_MW','Qload_Mvar'});

    branchTable = table(brNames, Pflow, Ploss, ...
        'VariableNames', {'Branch','Pflow_MW','Ploss_MW'});

    meta.PgenTotal  = sum(Pgen);
    meta.QgenTotal  = sum(Qgen);
    meta.PloadTotal = sum(Pload0*Sbase);
    meta.QloadTotal = sum(Qload0*Sbase);
    meta.PlossTotal = meta.PgenTotal - meta.PloadTotal;
    meta.LossPct    = 100 * meta.PlossTotal / meta.PgenTotal;
    meta.Source     = 'IEEE 9-Bus Newton-Raphson Solver';

    % Cross-validate against Simulink model if present
    if isfile(slxPath)
        try
            if ~bdIsLoaded(mdlName), load_system(slxPath); end
            LF = power_loadflow('-v2', mdlName, 'solve');
            if isstruct(LF) && isfield(LF, 'bus') && numel(LF.bus) == 9
                Sbase_MVA = 100;
                if isfield(LF, 'basePower'), Sbase_MVA = LF.basePower / 1e6; end
                Vpu = zeros(9,1); Vang = zeros(9,1);
                Pg  = zeros(9,1); Qg   = zeros(9,1);
                Pl  = zeros(9,1); Ql   = zeros(9,1);
                valid = 0;
                for k = 1:numel(LF.bus)
                    b = LF.bus(k);
                    idx = str2double(regexp(char(b.ID), '\d+', 'match', 'once'));
                    if isnan(idx) || idx < 1 || idx > 9, idx = k; end
                    if isfield(b, 'Vbus') && ~isempty(b.Vbus)
                        Vpu(idx)  = abs(b.Vbus);
                        Vang(idx) = rad2deg(angle(b.Vbus));
                        valid = valid + 1;
                    end
                    if isfield(b, 'Sgen') && ~isempty(b.Sgen)
                        Sg = scale_mva(b.Sgen, Sbase_MVA);
                        Pg(idx) = real(Sg); Qg(idx) = imag(Sg);
                    end
                    if isfield(b, 'Spqload') && ~isempty(b.Spqload)
                        Sl = scale_mva(b.Spqload, Sbase_MVA);
                        Pl(idx) = Pl(idx) + real(Sl); Ql(idx) = Ql(idx) + imag(Sl);
                    end
                    if isfield(b, 'Szload') && ~isempty(b.Szload)
                        Sz = scale_mva(b.Szload, Sbase_MVA);
                        Pl(idx) = Pl(idx) + real(Sz); Ql(idx) = Ql(idx) + imag(Sz);
                    end
                end
                if valid == 9 && all(Vpu > 0.5) && sum(Pg) > 100
                    busTable.V_pu       = Vpu;
                    busTable.Angle_deg  = Vang;
                    busTable.Pgen_MW    = Pg;
                    busTable.Qgen_Mvar  = Qg;
                    busTable.Pload_MW   = Pl;
                    busTable.Qload_Mvar = Ql;
                    meta.PgenTotal  = sum(Pg);
                    meta.QgenTotal  = sum(Qg);
                    meta.PloadTotal = sum(Pl);
                    meta.QloadTotal = sum(Ql);
                    meta.PlossTotal = meta.PgenTotal - meta.PloadTotal;
                    meta.LossPct    = 100 * meta.PlossTotal / meta.PgenTotal;
                    meta.Source     = [mdlName '.slx (Simulink power_loadflow)'];
                end
            end
        catch ME
            fprintf('Cross-check note (%s) — using exact Newton-Raphson solution.\n', ME.message);
        end
    end
end

function [n1Table, n1VoltMatrix] = run_n1_contingency_sweep(baseLoss)
    [brData, brNames, bType, ~, Vinit, Pgen0, Pload0, Qload0] = get_case9_wscc();
    lineIdx = 4:9; % Six 230 kV transmission lines
    nCases  = numel(lineIdx);

    outNames   = cell(nCases, 1);
    minV       = zeros(nCases, 1);
    worstBus   = zeros(nCases, 1);
    maxAngSpr  = zeros(nCases, 1);
    pLoss      = zeros(nCases, 1);
    deltaLoss  = zeros(nCases, 1);
    statusCol  = cell(nCases, 1);
    n1VoltMatrix = zeros(nCases, 9);

    for k = 1:nCases
        dropRow = lineIdx(k);
        outNames{k} = brNames{dropRow};
        subBr = brData;
        subBr(dropRow, :) = [];

        [Vc, Pgen, ~, ~, ~] = solve_nr_core(subBr, bType, Vinit, Pgen0, Pload0, Qload0, 1e-8, 30);
        Vmag = abs(Vc);
        Vang = rad2deg(angle(Vc));

        n1VoltMatrix(k, :) = Vmag';
        [minV(k), worstBus(k)] = min(Vmag);
        maxAngSpr(k) = max(Vang) - min(Vang);
        pLoss(k)     = sum(Pgen) - sum(Pload0)*100;
        deltaLoss(k) = pLoss(k) - baseLoss;

        if minV(k) < 0.90
            statusCol{k} = 'CRITICAL (<0.90)';
        elseif minV(k) < 0.95
            statusCol{k} = 'VIOLATION (<0.95)';
        else
            statusCol{k} = 'SECURE';
        end
    end

    n1Table = table(outNames, minV, worstBus, maxAngSpr, pLoss, deltaLoss, statusCol, ...
        'VariableNames', {'Outage','Min_V_pu','Worst_Bus','AngleSpread_deg', ...
                          'Ploss_MW','LossIncrease_MW','Status'});
end

function Y = build_ybus(brData, n)
    Y = zeros(n, n);
    for k = 1:size(brData, 1)
        i = brData(k,1); j = brData(k,2);
        y = 1 / complex(brData(k,3), brData(k,4));
        bsh = 1j * brData(k,5) / 2;
        Y(i,i) = Y(i,i) + y + bsh;
        Y(j,j) = Y(j,j) + y + bsh;
        Y(i,j) = Y(i,j) - y;
        Y(j,i) = Y(j,i) - y;
    end
end

function [Vc, Pgen, Qgen, Pflow, Ploss] = solve_nr_core(brData, bType, Vinit, Pgen0, Pload0, Qload0, tol, maxIter)
    n = 9; Sbase = 100;
    Y = build_ybus(brData, n);
    G = real(Y); B = imag(Y);
    V = Vinit; th = zeros(n, 1);
    Pspec = Pgen0 - Pload0; Qspec = -Qload0;
    pvpq = find(bType ~= 1); pq = find(bType == 3);

    for iter = 1:maxIter
        Vc = V .* exp(1j * th);
        Sc = Vc .* conj(Y * Vc);
        Pc = real(Sc); Qc = imag(Sc);
        mis = [Pspec(pvpq) - Pc(pvpq); Qspec(pq) - Qc(pq)];
        if max(abs(mis)) < tol, break; end
        J = build_jacobian(V, th, G, B, Pc, Qc, pvpq, pq);
        dx = J \ mis;
        th(pvpq) = th(pvpq) + dx(1:numel(pvpq));
        V(pq)    = V(pq)    + dx(numel(pvpq)+1:end);
    end

    Vc = V .* exp(1j * th);
    Sc = Vc .* conj(Y * Vc) * Sbase;
    Pgen = zeros(n,1); Qgen = zeros(n,1);
    for i = 1:n
        if bType(i) ~= 3
            Pgen(i) = real(Sc(i)) + Pload0(i)*Sbase;
            Qgen(i) = imag(Sc(i)) + Qload0(i)*Sbase;
        end
    end

    nb = size(brData, 1);
    Pflow = zeros(nb,1); Ploss = zeros(nb,1);
    for k = 1:nb
        i = brData(k,1); j = brData(k,2);
        y = 1 / complex(brData(k,3), brData(k,4));
        bsh = 1j * brData(k,5) / 2;
        Sij = Vc(i) * conj((Vc(i) - Vc(j))*y + Vc(i)*bsh) * Sbase;
        Sji = Vc(j) * conj((Vc(j) - Vc(i))*y + Vc(j)*bsh) * Sbase;
        Pflow(k) = max(abs(real(Sij)), abs(real(Sji)));
        Ploss(k) = real(Sij + Sji);
    end
end

function info = solve_nr_bench(brData, bType, Vinit, Pgen0, Pload0, Qload0, tol, maxIter)
    n = 9; Y = build_ybus(brData, n); G = real(Y); B = imag(Y);
    V = Vinit; th = zeros(n, 1);
    Pspec = Pgen0 - Pload0; Qspec = -Qload0;
    pvpq = find(bType ~= 1); pq = find(bType == 3);
    errHist = zeros(maxIter, 1); iters = maxIter;

    for iter = 1:maxIter
        Vc = V .* exp(1j * th);
        Sc = Vc .* conj(Y * Vc);
        Pc = real(Sc); Qc = imag(Sc);
        mis = [Pspec(pvpq) - Pc(pvpq); Qspec(pq) - Qc(pq)];
        errHist(iter) = max(abs(mis));
        if errHist(iter) < tol
            iters = iter - 1; errHist = errHist(1:iter); break;
        end
        J = build_jacobian(V, th, G, B, Pc, Qc, pvpq, pq);
        dx = J \ mis;
        th(pvpq) = th(pvpq) + dx(1:numel(pvpq));
        V(pq)    = V(pq)    + dx(numel(pvpq)+1:end);
    end
    info.Vc = V .* exp(1j * th);
    info.iters = iters;
    info.errHist = errHist;
end

function info = solve_gs_bench(brData, bType, Vinit, Pgen0, Pload0, Qload0, tol, maxIter, alpha)
    n = 9; Y = build_ybus(brData, n);
    Vc = Vinit + 0j;
    Pspec = Pgen0 - Pload0; Qspec = -Qload0;
    pvpq = find(bType ~= 1); pq = find(bType == 3);
    errHist = zeros(maxIter, 1); iters = maxIter;

    for iter = 1:maxIter
        Sc = Vc .* conj(Y * Vc);
        mis = [Pspec(pvpq) - real(Sc(pvpq)); Qspec(pq) - imag(Sc(pq))];
        errHist(iter) = max(abs(mis));
        if errHist(iter) < tol
            iters = iter - 1; errHist = errHist(1:iter); break;
        end
        for i = 1:n
            if bType(i) == 1, continue; end
            sumYV = Y(i,:)*Vc - Y(i,i)*Vc(i);
            if bType(i) == 3
                Vnew = (1/Y(i,i)) * ((Pspec(i) - 1j*Qspec(i))/conj(Vc(i)) - sumYV);
                Vc(i) = Vc(i) + alpha * (Vnew - Vc(i));
            else
                Qi = -imag(conj(Vc(i)) * (Y(i,:)*Vc));
                Vtmp = (1/Y(i,i)) * ((Pspec(i) - 1j*Qi)/conj(Vc(i)) - sumYV);
                Vc(i) = Vinit(i) * exp(1j * angle(Vtmp));
            end
        end
    end
    info.Vc = Vc;
    info.iters = iters;
    info.errHist = errHist;
end

function J = build_jacobian(V, th, G, B, Pc, Qc, pvpq, pq)
    n1 = numel(pvpq); n2 = numel(pq);
    J11 = zeros(n1,n1); J12 = zeros(n1,n2);
    J21 = zeros(n2,n1); J22 = zeros(n2,n2);
    for a = 1:n1
        i = pvpq(a);
        for b = 1:n1
            j = pvpq(b);
            if i == j, J11(a,b) = -Qc(i) - B(i,i)*V(i)^2;
            else,      J11(a,b) = V(i)*V(j)*(G(i,j)*sin(th(i)-th(j)) - B(i,j)*cos(th(i)-th(j)));
            end
        end
        for b = 1:n2
            j = pq(b);
            if i == j, J12(a,b) = Pc(i)/V(i) + G(i,i)*V(i);
            else,      J12(a,b) = V(i)*(G(i,j)*cos(th(i)-th(j)) + B(i,j)*sin(th(i)-th(j)));
            end
        end
    end
    for a = 1:n2
        i = pq(a);
        for b = 1:n1
            j = pvpq(b);
            if i == j, J21(a,b) = Pc(i) - G(i,i)*V(i)^2;
            else,      J21(a,b) = -V(i)*V(j)*(G(i,j)*cos(th(i)-th(j)) + B(i,j)*sin(th(i)-th(j)));
            end
        end
        for b = 1:n2
            j = pq(b);
            if i == j, J22(a,b) = Qc(i)/V(i) - B(i,i)*V(i);
            else,      J22(a,b) = V(i)*(G(i,j)*sin(th(i)-th(j)) - B(i,j)*cos(th(i)-th(j)));
            end
        end
    end
    J = [J11 J12; J21 J22];
end

function S_mva = scale_mva(S_raw, Sbase_MVA)
    if abs(S_raw) > 1e4
        S_mva = S_raw / 1e6;
    elseif abs(S_raw) < 10 && abs(S_raw) > 0
        S_mva = S_raw * Sbase_MVA;
    else
        S_mva = S_raw;
    end
end

function style_axes(ax, C)
    set(ax, 'Color', C.card, 'Box', 'off', 'YGrid', 'on', 'XGrid', 'off', ...
        'GridColor', C.grid, 'GridAlpha', 1, 'FontSize', 10, ...
        'XColor', C.navy, 'YColor', C.navy, 'LineWidth', 1);
end

function save_high_dpi(figHandle, filename)
    try
        exportgraphics(figHandle, filename, 'Resolution', 300);
    catch
        print(figHandle, filename, '-dpng', '-r300');
    end
end
