
%% Atmospheric Plasma Jet Engine
% Stage 5 - Energy Efficiency Model

clear;
clc;
close all;

%% 1. Ambient Conditions

T01 = 300;
p_amb = 101325;
p01 = p_amb;
v_inf = 0;

%% 2. Air Properties

cp = 1005;
gamma = 1.4;
R = 287;

%% 3. Compressor Parameters

mdot = 0.001;
PR = 1.2;
eta_c = 0.75;
eta_m = 0.90;

%% 4. Compressor Model

p02 = p01 * PR;

T02s = T01 * PR^((gamma-1)/gamma);

T02 = T01 + (T02s-T01)/eta_c;

P_comp = mdot*cp*(T02-T01);

P_comp_el = P_comp/eta_m;

P_motor_loss = P_comp_el-P_comp;

%% 5. Plasma Chamber

P_el = [0, 400];

eta_th = 0.60;

P_th = eta_th.*P_el;

P_plasma_loss = P_el-P_th;

T03 = T02 + P_th./(mdot*cp);

% Neglect total pressure losses
p03 = p02;

%% 6. Nozzle Model

PR_critical = (2/(gamma+1))^(gamma/(gamma-1));

PR_actual = p_amb/p03;

if PR_actual <= PR_critical

    p_e = p03*PR_critical;

else

    p_e = p_amb;

end

T_e = T03.*(p_e/p03)^((gamma-1)/gamma);

v_e = sqrt(2*cp.*(T03-T_e));

rho_e = p_e./(R.*T_e);

A_e = mdot./(rho_e.*v_e);

%% 7. Thrust Model

F_momentum = mdot.*(v_e-v_inf);

F_pressure = (p_e-p_amb).*A_e;

F_total = F_momentum+F_pressure;

%% 8. Power Calculations

% Total electrical power
P_total = P_comp_el+P_el;

% Jet kinetic power
P_jet = 0.5*mdot.*(v_e.^2-v_inf^2);

% Exhaust thermal power
P_exhaust = mdot*cp.*(T_e-T01);

% Total conversion losses
P_loss = P_motor_loss+P_plasma_loss;

%% 9. Efficiency Calculations

% Electrical-to-jet kinetic efficiency [%]
eta_jet = (P_jet./P_total)*100;

% Thrust-to-power ratio [N/kW]
TPR = (F_total./P_total)*1000;

% Additional thrust
F_extra = F_total(2)-F_total(1);

% Additional jet kinetic power
P_jet_extra = P_jet(2)-P_jet(1);

% Incremental plasma efficiency [%]
eta_extra = (P_jet_extra/P_el(2))*100;

% Additional thrust-to-power ratio [N/kW]
TPR_extra = (F_extra/P_el(2))*1000;

%% 10. Energy Balance Verification

P_balance = P_total-P_jet-P_exhaust-P_loss;

%% 11. Display Results

fprintf('PLASMA ENGINE EFFICIENCY MODEL\n');
fprintf('--------------------------------\n');

names = {'PLASMA OFF','PLASMA ON'};

for i = 1:2

    fprintf('\n%s\n', names{i});

    fprintf('Thrust: %.5f N\n', F_total(i));

    fprintf('Total Electrical Power: %.2f W\n', ...
        P_total(i));

    fprintf('Jet Kinetic Power: %.2f W\n', ...
        P_jet(i));

    fprintf('Exhaust Thermal Power: %.2f W\n', ...
        P_exhaust(i));

    fprintf('Total Power Loss: %.2f W\n', ...
        P_loss(i));

    fprintf('Jet Efficiency: %.2f %%\n', ...
        eta_jet(i));

    fprintf('Thrust-to-Power Ratio: %.3f N/kW\n', ...
        TPR(i));

    fprintf('Energy Balance Residual: %.8f W\n', ...
        P_balance(i));

end

fprintf('\nPLASMA CONTRIBUTION\n');

fprintf('Additional Thrust: %.5f N\n', F_extra);

fprintf('Additional Jet Power: %.2f W\n', ...
    P_jet_extra);

fprintf('Incremental Plasma Efficiency: %.2f %%\n', ...
    eta_extra);

fprintf('Additional Thrust-to-Power: %.3f N/kW\n', ...
    TPR_extra);

%% 12. Efficiency Comparison

figure;

bar(eta_jet);

xticks([1 2]);

xticklabels({'Plasma OFF','Plasma ON'});

ylabel('Jet Kinetic Efficiency [%]');

title('Energy Efficiency Comparison');

grid on;

%% 13. Thrust-to-Power Comparison

figure;

bar(TPR);

xticks([1 2]);

xticklabels({'Plasma OFF','Plasma ON'});

ylabel('Thrust-to-Power Ratio [N/kW]');

title('Thrust-to-Power Comparison');

grid on;

%% 14. Energy Distribution

figure;

pie([P_jet(2), P_exhaust(2), P_loss(2)]);

legend('Jet Kinetic Power', ...
       'Exhaust Thermal Power', ...
       'Conversion Losses', ...
       'Location','bestoutside');

title('Energy Distribution - Plasma ON');
