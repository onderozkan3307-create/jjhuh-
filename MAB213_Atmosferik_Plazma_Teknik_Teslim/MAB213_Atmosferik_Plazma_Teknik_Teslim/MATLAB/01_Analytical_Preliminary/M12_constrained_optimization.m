
%% M12 - Constrained Engine Optimization

clearvars;
clc;
close all;

%% 1. Import previous optimization results

Results = readtable('Optimization_Results.csv');

%% 2. Design constraints

Dmax = 8;       % mm
Tmax = 650;     % K
Pmin = 100;     % W

%% 3. Case A - Unconstrained reference

[~,idxA] = max(Results.Thrust_N);
CaseA = Results(idxA,:);

%% 4. Case B - Constrained optimization

valid = ...
    Results.NozzleDiameter_mm <= Dmax & ...
    Results.ChamberTemperature_K <= Tmax;

Feasible = Results(valid,:);

assert(~isempty(Feasible), ...
    'No feasible design found.');

[~,idxB] = max(Feasible.Thrust_N);
CaseB = Feasible(idxB,:);

%% 5. Case C - Plasma heating active

validPlasma = Feasible.PlasmaPower_W >= Pmin;

PlasmaDesigns = Feasible(validPlasma,:);

assert(~isempty(PlasmaDesigns), ...
    'No feasible plasma design found.');

[~,idxC] = max(PlasmaDesigns.Thrust_N);
CaseC = PlasmaDesigns(idxC,:);

%% 6. Compare best designs

Comparison = [CaseA; CaseB; CaseC];

Comparison.Case = [
    "Unconstrained"
    "Constrained"
    "Plasma Active"
];

Comparison = movevars(Comparison, ...
    'Case','Before',1);

disp(Comparison);

writetable(Comparison, ...
    'Constrained_Optimization_Results.csv');

%% 7. Thrust comparison

figure('Name','Thrust Comparison');

bar(categorical( ...
    Comparison.Case, ...
    Comparison.Case), ...
    Comparison.Thrust_N);

ylabel('Thrust [N]');
title('Constrained Thrust Optimization');
grid on;

%% 8. Efficiency comparison

figure('Name','Efficiency Comparison');

bar(categorical( ...
    Comparison.Case, ...
    Comparison.Case), ...
    Comparison.Efficiency_pct);

ylabel('Jet Kinetic Efficiency [%]');
title('Efficiency Comparison');
grid on;

%% 9. Nozzle diameter comparison

figure('Name','Nozzle Diameter');

bar(categorical( ...
    Comparison.Case, ...
    Comparison.Case), ...
    Comparison.NozzleDiameter_mm);

hold on;

yline(Dmax,'r--','Diameter Limit');

ylabel('Nozzle Diameter [mm]');
title('Geometrical Constraints');
grid on;

%% 10. Feasible design space

figure('Name','Feasible Design Space');

scatter( ...
    Feasible.NozzleDiameter_mm, ...
    Feasible.Thrust_N, ...
    25,Feasible.PlasmaPower_W,'filled');

xlabel('Nozzle Diameter [mm]');
ylabel('Thrust [N]');
title('Feasible Engine Designs');

cb = colorbar;
cb.Label.String = 'Plasma Power [W]';

grid on;

%% 11. Thrust improvement

F_baseline = 0.262;

Improvement = ...
    Comparison.Thrust_N./F_baseline;

disp('Thrust improvement factors:');
disp(Improvement);
