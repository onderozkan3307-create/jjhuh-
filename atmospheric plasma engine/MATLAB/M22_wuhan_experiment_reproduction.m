%% M22 - Reproduction of Ye, Li and Tang (2020) response
% Source: AIP Advances 10, 099102, doi:10.1063/5.0016674
% Reproduces the published equations, not an experimental validation.
% The pressure inferred from a steel ball is NOT free-jet thrust.
clearvars; clc; close all;

%% 1. Published reference conditions (SI units)
Pmw = 400;           % reported microwave power [W], not wall-plug power
Qair = 5e-4;         % reference volumetric flow in Eq. (1) [m^3/s]
rho = 1.23;          % assumed air density [kg/m^3]
cv = 720;            % constant-volume specific heat [J/(kg K)]
cp = 1005;           % constant-pressure specific heat, assumed [J/(kg K)]
T0 = 300;            % reference temperature [K]
pair = 107000;       % reported incoming air pressure [Pa]
patm = 101000;       % reported atmospheric pressure [Pa]
p_meas = 24000;      % reported ball-inferred gauge pressure [Pa]
D = 0.024;           % tube internal diameter [m]
A = pi*D^2/4;
mdot = rho*Qair;

%% 2. Reproduce the published equations exactly
DT_cv = Pmw/(mdot*cv);                   % Eq. (1)
p_paper = pair*DT_cv/T0 - patm;          % Eq. (2), as printed
ratio_paper = p_meas/p_paper;            % authors' pressure-based ratio
F_ball = p_meas*A;                       % equivalent pressure force [N]

%% 3. Separate textbook idealizations (not predictions of this device)
% Closed, rigid, fixed-mass ideal gas initially at pair and T0:
% p_final = pair*(T0+DT_cv)/T0. This is not a steady open-flow model.
p_rigid_gauge = pair*(1+DT_cv/T0)-patm;
% Steady flow, constant cp, no shaft work, negligible change in KE/PE:
% Delta total temperature = net heat rate/(mdot*cp).
eta_assumed = 0.60;  % our earlier assumption, not measured in the paper
DT_cp_ideal = Pmw/(mdot*cp);
DT_cp_60 = eta_assumed*DT_cp_ideal;

%% 4. Report and export reference results
Quantity = ["Mass flow [g/s]"; "Paper Eq. 1 temperature rise [K]"; ...
    "Paper Eq. 2 pressure [kPa]"; "Reported ball pressure [kPa]"; ...
    "Paper pressure ratio [%]"; "Ball equivalent pressure force [N]"; ...
    "Closed rigid gas gauge pressure [kPa]"; ...
    "Steady flow ideal total temperature rise [K]"; ...
    "Steady flow 60% total temperature rise [K]"];
Value = [1000*mdot; DT_cv; p_paper/1000; p_meas/1000; ...
    100*ratio_paper; F_ball; p_rigid_gauge/1000; DT_cp_ideal; DT_cp_60];
Results = table(Quantity,Value);
disp('M22 - Reference condition results:'); disp(Results);
fprintf('\nWARNING: Ball force is not measured free-jet thrust.\n');
fprintf('Pressure ratio is not measured microwave absorption or jet efficiency.\n');
fprintf('The 60%% thermal fraction is an assumption, not an experimental result.\n');
fprintf('The paper uses inconsistent airflow units elsewhere; Eq. (1) uses 0.5 L/s.\n');

%% 5. Sensitivity to microwave power at the reference mass flow
P = (0:5:500).';
DTcvSweep = P/(mdot*cv);
DTcpSweep = P/(mdot*cp);
DTcp60Sweep = eta_assumed*DTcpSweep;
pPaperSweep = (pair*DTcvSweep/T0-patm)/1000;
pRigidSweep = (pair*(1+DTcvSweep/T0)-patm)/1000;
Sweep = table(P,DTcvSweep,DTcpSweep,DTcp60Sweep,pPaperSweep,pRigidSweep, ...
    'VariableNames',{'MicrowavePower_W','PaperDeltaT_K','FlowIdealDeltaT0_K', ...
    'Flow60pctDeltaT0_K','PaperEq2Pressure_kPa','RigidGasGaugePressure_kPa'});

fig = figure('Name','M22 - Wuhan reference equations','Color','w','Position',[80 80 1250 780]);
tiledlayout(2,2,'TileSpacing','compact','Padding','compact');
nexttile; plot(P,DTcvSweep,'LineWidth',1.8); hold on;
plot(P,DTcpSweep,'--','LineWidth',1.8); plot(P,DTcp60Sweep,':','LineWidth',2);
xline(Pmw,':','HandleVisibility','off'); grid on;
xlabel('Microwave power [W]'); ylabel('Temperature rise [K]');
title('Temperature-rise assumptions');
legend('Paper: c_v','Steady flow: c_p, 100%','Steady flow: c_p, 60%','Location','northwest');
nexttile; plot(P,pPaperSweep,'LineWidth',1.8); hold on;
plot(P,pRigidSweep,'--','LineWidth',1.8); plot(Pmw,p_meas/1000,'ko','MarkerFaceColor','k');
yline(0,':','HandleVisibility','off'); grid on;
xlabel('Microwave power [W]'); ylabel('Pressure relative to ambient [kPa]');
title('Pressure models (not free-jet predictions)');
legend('Paper Eq. 2 as printed','Closed rigid ideal gas','Reported ball pressure','Location','northwest');
nexttile; bar(categorical({'Paper cv','Flow cp ideal','Flow cp 60%'},{'Paper cv','Flow cp ideal','Flow cp 60%'}),[DT_cv DT_cp_ideal DT_cp_60]);
ylabel('Temperature rise [K]'); title('400 W reference'); grid on;
nexttile; bar(categorical({'Paper Eq. 2','Ball pressure','Rigid gas'},{'Paper Eq. 2','Ball pressure','Rigid gas'}),[p_paper p_meas p_rigid_gauge]/1000);
ylabel('Pressure [kPa]'); title('400 W: distinct pressure quantities'); grid on;
sgtitle('M22 | Published equations vs idealized energy models');

%% 6. Save next to this script
outDir = fileparts(mfilename('fullpath'));
if isempty(outDir), outDir = pwd; end
writetable(Results,fullfile(outDir,'M22_Wuhan_Reference_Results.csv'));
writetable(Sweep,fullfile(outDir,'M22_Wuhan_Power_Sweep.csv'));
save(fullfile(outDir,'M22_Wuhan_Reference_Data.mat'),'Pmw','Qair','rho','cv','cp', ...
    'T0','pair','patm','p_meas','D','A','mdot','DT_cv','p_paper','ratio_paper', ...
    'F_ball','p_rigid_gauge','eta_assumed','DT_cp_ideal','DT_cp_60','Results','Sweep');
exportgraphics(fig,fullfile(outDir,'M22_Wuhan_Reference_Figure.png'),'Resolution',200);
