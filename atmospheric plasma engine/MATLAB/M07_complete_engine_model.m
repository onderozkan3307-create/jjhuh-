
%% Atmospheric Plasma Jet Engine
% Stage 7 - Complete Fixed Geometry Engine Model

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

%% 3. Engine Parameters

PR = 1.2;

eta_c = 0.75;
eta_m = 0.90;
eta_th = 0.60;

P_ref = 400;
mdot_ref = 0.001;

%% 4. Compressor Model

p02 = p01 * PR;

T02s = T01 * PR^((gamma-1)/gamma);

T02 = T01 + (T02s-T01)/eta_c;

% Neglect plasma chamber pressure losses
p03 = p02;

%% 5. Reference Operating Point

T03_ref = T02 + ...
    eta_th*P_ref/(mdot_ref*cp);

PR_critical = ...
    (2/(gamma+1))^(gamma/(gamma-1));

p_e = max(p_amb,p03*PR_critical);

r = (p_e/p03)^((gamma-1)/gamma);

T_e_ref = T03_ref*r;

v_e_ref = sqrt(2*cp*(T03_ref-T_e_ref));

rho_e_ref = p_e/(R*T_e_ref);

%% 6. Fixed Nozzle Geometry

A_e = mdot_ref/(rho_e_ref*v_e_ref);

D_e = sqrt(4*A_e/pi);

% Fixed geometry mass flow coefficient

K = A_e*p_e/(R*r)*sqrt(2*cp*(1-r));

%% 7. Plasma Power Range

P_el = 0:10:500;

P_th = eta_th.*P_el;

%% 8. Variable Mass Flow Calculation

B = P_th./cp;

% Positive root of the quadratic equation

mdot = 2*K^2./ ...
    (B + sqrt(B.^2 + 4*T02*K^2));

%% 9. Plasma Chamber

T03 = T02 + P_th./(mdot.*cp);

%% 10. Nozzle Model

T_e = T03.*r;

v_e = sqrt(2*cp.*(T03-T_e));

rho_e = p_e./(R.*T_e);

Mach_e = v_e./sqrt(gamma.*R.*T_e);

%% 11. Mass Conservation Check

mdot_check = rho_e.*A_e.*v_e;

mass_residual = mdot-mdot_check;

%% 12. Compressor Power

P_comp = mdot.*cp.*(T02-T01);

P_comp_el = P_comp./eta_m;

%% 13. Thrust Model

F_momentum = mdot.*(v_e-v_inf);

F_pressure = (p_e-p_amb)*A_e;

F = F_momentum + F_pressure;

%% 14. Total Electrical Power

P_total = P_comp_el + P_el;

%% 15. Energy Efficiency

P_jet = 0.5.*mdot.*v_e.^2;

eta_jet = 100.*P_jet./P_total;

TPR = 1000.*F./P_total;

%% 16. Energy Balance

P_motor_loss = P_comp_el-P_comp;

P_plasma_loss = P_el-P_th;

P_loss = P_motor_loss+P_plasma_loss;

P_exhaust = mdot.*cp.*(T_e-T01);

energy_residual = P_total ...
    - P_jet - P_exhaust - P_loss;

%% 17. Reference Results

[~,i_ref] = min(abs(P_el-P_ref));

fprintf('COMPLETE PLASMA ENGINE MODEL\n');
fprintf('--------------------------------\n');

fprintf('Fixed Nozzle Diameter: %.4f mm\n', ...
    D_e*1000);

fprintf('Fixed Nozzle Area: %.4e m^2\n',A_e);

fprintf('Compressor Outlet Pressure: %.2f Pa\n', ...
    p02);

fprintf('\nREFERENCE OPERATING POINT\n');

fprintf('Plasma Power: %.2f W\n',P_ref);

fprintf('Mass Flow: %.4f g/s\n', ...
    mdot(i_ref)*1000);

fprintf('Total Temperature: %.2f K\n', ...
    T03(i_ref));

fprintf('Exit Temperature: %.2f K\n', ...
    T_e(i_ref));

fprintf('Exit Velocity: %.2f m/s\n', ...
    v_e(i_ref));

fprintf('Mach Number: %.4f\n',Mach_e(i_ref));

fprintf('Thrust: %.5f N\n',F(i_ref));

fprintf('Total Electrical Power: %.2f W\n', ...
    P_total(i_ref));

fprintf('Jet Efficiency: %.2f %%\n', ...
    eta_jet(i_ref));

fprintf('Thrust-to-Power: %.3f N/kW\n', ...
    TPR(i_ref));

fprintf('\nPLASMA OFF\n');

fprintf('Mass Flow: %.4f g/s\n',mdot(1)*1000);

fprintf('Exit Velocity: %.2f m/s\n',v_e(1));

fprintf('Thrust: %.5f N\n',F(1));

fprintf('Total Power: %.2f W\n',P_total(1));

fprintf('\nMODEL VERIFICATION\n');

fprintf('Maximum Mass Residual: %.3e kg/s\n', ...
    max(abs(mass_residual)));

fprintf('Maximum Energy Residual: %.3e W\n', ...
    max(abs(energy_residual)));

%% 18. Figure 1 - Temperature

figure('Name','Temperature');

plot(P_el,T03,'LineWidth',2);
hold on;
plot(P_el,T_e,'--','LineWidth',2);

xlabel('Plasma Power [W]');
ylabel('Temperature [K]');

title('Engine Temperature');

legend('Total Temperature','Exit Temperature');

grid on;

%% 19. Figure 2 - Mass Flow

figure('Name','Mass Flow');

plot(P_el,mdot*1000,'LineWidth',2);

xlabel('Plasma Power [W]');
ylabel('Mass Flow Rate [g/s]');

title('Fixed Geometry Mass Flow');

grid on;

%% 20. Figure 3 - Exit Velocity

figure('Name','Exit Velocity');

plot(P_el,v_e,'LineWidth',2);

xlabel('Plasma Power [W]');
ylabel('Exit Velocity [m/s]');

title('Nozzle Exit Velocity');

grid on;

%% 21. Figure 4 - Thrust

figure('Name','Thrust');

plot(P_el,F,'LineWidth',2);

xlabel('Plasma Power [W]');
ylabel('Thrust [N]');

title('Fixed Geometry Thrust');

ylim([0 1.2*max(F)]);

grid on;

%% 22. Figure 5 - Energy Efficiency

figure('Name','Efficiency');

plot(P_el,eta_jet,'LineWidth',2);

xlabel('Plasma Power [W]');
ylabel('Jet Kinetic Efficiency [%]');

title('Engine Efficiency');

grid on;

%% 23. Figure 6 - Thrust-to-Power

figure('Name','Thrust-to-Power');

plot(P_el,TPR,'LineWidth',2);

xlabel('Plasma Power [W]');
ylabel('Thrust-to-Power [N/kW]');

title('Thrust-to-Power Performance');

grid on;

%% 24. Export Results

Results = table(P_el(:),mdot(:)*1000, ...
    T03(:),T_e(:),v_e(:), ...
    Mach_e(:),F(:),P_total(:), ...
    eta_jet(:),TPR(:), ...
    'VariableNames', ...
    {'PlasmaPower_W','MassFlow_g_s', ...
    'TotalTemperature_K','ExitTemperature_K', ...
    'ExitVelocity_m_s','MachNumber', ...
    'Thrust_N','TotalPower_W', ...
    'JetEfficiency_pct','ThrustToPower_N_kW'});

writetable(Results,'Complete_Engine_Results.csv');

%% 25. Save Simulink Parameters

% Assumed effective thermal capacitance
C_th = 5.025;

save('Engine_Parameters.mat', ...
    'T01','T02','T03_ref','p_amb', ...
    'p02','p03','p_e','cp','gamma','R', ...
    'PR','eta_c','eta_m','eta_th', ...
    'P_ref','mdot_ref','A_e','D_e', ...
    'C_th','K','r');

fprintf('\nResults exported successfully.\n');
fprintf('Simulink parameters saved successfully.\n');
