%% run_all.m
% Master Runner — IEEE 9-Bus Load Flow, NR vs. GS & N-1 Contingency Project
%
% Folder Layout:
%   models/   -> IEEE9_Bus_Simulink_Clean.slx (auto-built once)
%   scripts/  -> build_IEEE9_model.m (auto-deletes after build), graphs.m
%   results/  -> CSV tables & MAT workspace
%   figures/  -> 300-DPI LinkedIn-ready charts & executive summary table

clear; clc; close all;

% Resolve project root cleanly
thisFile = mfilename('fullpath');
if isempty(thisFile)
    projRoot = pwd;
else
    projRoot = fileparts(thisFile);
end

% Ensure standard project folders exist
folders = {'figures', 'models', 'results', 'scripts'};
for k = 1:numel(folders)
    p = fullfile(projRoot, folders{k});
    if ~isfolder(p), mkdir(p); end
end

addpath(fullfile(projRoot, 'scripts'));

modelFile   = fullfile(projRoot, 'models',  'IEEE9_Bus_Simulink_Clean.slx');
builderFile = fullfile(projRoot, 'scripts', 'build_IEEE9_model.m');

fprintf('=================================================================\n');
fprintf('  IEEE 9-BUS LOAD FLOW & N-1 CONTINGENCY PROJECT — RUN ALL\n');
fprintf('=================================================================\n');

% Step 1: Build Simulink model into models/ (builder deletes itself upon success)
if isfile(builderFile)
    fprintf('\n[1/2] Running Simulink model builder...\n');
    run(builderFile);
elseif isfile(modelFile)
    fprintf('\n[1/2] Found existing Simulink model: %s\n', modelFile);
else
    warning('Neither build_IEEE9_model.m nor %s was found. Continuing with MATLAB solvers.', modelFile);
end

% Step 2: Run solvers (NR, GS, Simulink cross-check, N-1 sweep) & export LinkedIn visuals
fprintf('\n[2/2] Running load flow solvers, N-1 contingency sweep & exporting figures...\n');
graphs();

fprintf('\n=================================================================\n');
fprintf('  ALL DONE! Check folders:\n');
fprintf('    - models/   : IEEE9_Bus_Simulink_Clean.slx\n');
fprintf('    - results/  : CSV & MAT output tables\n');
fprintf('    - figures/  : 4 LinkedIn-ready 300-DPI PNGs\n');
fprintf('=================================================================\n');
