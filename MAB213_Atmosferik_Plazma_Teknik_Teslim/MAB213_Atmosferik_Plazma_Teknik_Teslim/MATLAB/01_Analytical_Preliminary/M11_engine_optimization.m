
%% M11 - Plasma Engine Optimization
% Equal total electrical power comparison

clearvars;
clc;
close all;

%% 1. Physical parameters

T01 = 300;
pamb = 101325;

cp = 1005;
gamma = 1.4;
R = 287;

eta_c = 0.75;
eta_m = 0.90;
eta_th = 0.60;

Ptotal = 375.8678;

%% 2. Optimization parameters

PR_range = 1.10:0.05:1.80;

alpha_ref = 348.1009 / Ptotal;

alpha_range = unique([0:0.01:0.95, alpha_ref]);

[PR,alpha] = meshgrid(PR_range,alpha_range);

%% 3. Electrical power distribution

Pplasma = alpha .* Ptotal;
Pcomp = (1-alpha) .* Ptotal;

%% 4. Compressor model

T02 = T01 .* ...
    (1+(PR.^((gamma-1)/gamma)-1)./eta_c);

p02 = pamb .* PR;

mdot = Pcomp .* eta_m ./ ...
    (cp.*(T02-T01));

%% 5. Plasma chamber model

Qthermal = eta_th .* Pplasma;

T03 = T02 + Qthermal ./ (mdot.*cp);

p03 = p02;

%% 6. Ideal convergent nozzle

pe = pamb;

Te = T03 .* ...
    (pe./p03).^((gamma-1)/gamma);

ve = sqrt(2.*cp.*(T03-Te));

rho_e = pe./(R.*Te);

Mach = ve./sqrt(gamma.*R.*Te);

%% 7. Required nozzle geometry

Ae = mdot./(rho_e.*ve);

De = sqrt(4.*Ae./pi);

De_mm = De.*1000;

%% 8. Engine performance

F = mdot.*ve;

Pjet = 0.5.*mdot.*ve.^2;

etaJet = 100.*Pjet./Ptotal;

TPR = 1000.*F./Ptotal;

%% 9. Export results

Results = table( ...
    PR(:), ...
    alpha(:).*100, ...
    Pplasma(:), ...
    Pcomp(:), ...
    Qthermal(:), ...
    mdot(:).*1000, ...
    T03(:), ...
    Te(:), ...
    ve(:), ...
    Mach(:), ...
    De_mm(:), ...
    F(:), ...
    etaJet(:), ...
    TPR(:), ...
    'VariableNames',{ ...
    'PressureRatio', ...
    'PlasmaPowerShare_pct', ...
    'PlasmaPower_W', ...
    'CompressorPower_W', ...
    'ThermalPower_W', ...
    'MassFlow_g_s', ...
    'ChamberTemperature_K', ...
    'ExitTemperature_K', ...
    'ExitVelocity_m_s', ...
    'MachNumber', ...
    'NozzleDiameter_mm', ...
    'Thrust_N', ...
    'Efficiency_pct', ...
    'ThrustToPower_N_kW'});

writetable(Results,'Optimization_Results.csv');

%% 10. Maximum thrust within sampled range

[~,idx] = max(Results.Thrust_N);

BestDesign = Results(idx,:);

disp('Maximum theoretical thrust case:');
disp(BestDesign);

%% 11. Reference pressure ratio comparison

idx12 = abs(PR-1.2)<1e-9;

figure('Name','Equal Power Comparison');

tiledlayout(2,2);

nexttile;
plot(Pplasma(idx12),F(idx12),'LineWidth',2);
xlabel('Plasma Power [W]');
ylabel('Thrust [N]');
title('Plasma Power vs Thrust');
grid on;

nexttile;
plot(Pplasma(idx12),mdot(idx12)*1000, ...
    'LineWidth',2);
xlabel('Plasma Power [W]');
ylabel('Mass Flow Rate [g/s]');
title('Plasma Power vs Mass Flow');
grid on;

nexttile;
plot(Pplasma(idx12),ve(idx12),'LineWidth',2);
xlabel('Plasma Power [W]');
ylabel('Exit Velocity [m/s]');
title('Plasma Power vs Velocity');
grid on;

nexttile;
plot(Pplasma(idx12),etaJet(idx12), ...
    'LineWidth',2);
xlabel('Plasma Power [W]');
ylabel('Efficiency [%]');
title('Plasma Power vs Efficiency');
grid on;

%% 12. Thrust optimization surface

figure('Name','Thrust Optimization');

surf(PR,alpha.*100,F, ...
    'EdgeColor','none');

xlabel('Compressor Pressure Ratio');
ylabel('Plasma Power Share [%]');
zlabel('Thrust [N]');

title('Theoretical Thrust at Equal Total Power');

colorbar;
grid on;
view(135,30);

%% 13. Required nozzle diameter map

figure('Name','Required Nozzle Diameter');

surf(PR,alpha.*100,De_mm, ...
    'EdgeColor','none');

xlabel('Compressor Pressure Ratio');
ylabel('Plasma Power Share [%]');
zlabel('Nozzle Diameter [mm]');

title('Required Nozzle Diameter');

colorbar;
grid on;
view(135,30);

