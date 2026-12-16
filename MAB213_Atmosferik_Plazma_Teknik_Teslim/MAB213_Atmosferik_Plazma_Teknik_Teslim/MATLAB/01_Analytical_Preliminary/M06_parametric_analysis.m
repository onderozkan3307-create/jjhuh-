
%% Atmospheric Plasma Jet Engine
% Stage 6 - Parametric Performance Analysis

clear;
clc;
close all;

%% 1. Ambient Conditions and Air Properties

T01 = 300;
p_amb = 101325;

cp = 1005;
gamma = 1.4;
R = 287;

%% 2. Engine Efficiencies

eta_c = 0.75;
eta_m = 0.90;
eta_th = 0.60;

PR_ref = 1.2;
mdot_ref = 0.001;
P_ref = 400;

%% 3. Parametric Ranges

P_range = 0:10:500;

mdot_range = 0.001:0.0001:0.003;

PR_range = 1.10:0.05:1.80;

[P, M] = meshgrid(P_range, mdot_range);

%% 4. Compressor Model

p02 = p_amb * PR_ref;

T02s = T01 * PR_ref^((gamma-1)/gamma);

T02 = T01 + (T02s-T01)/eta_c;

P_comp_el = M.*cp.*(T02-T01)/eta_m;

%% 5. Plasma Chamber Model

P_th = eta_th.*P;

T03 = T02 + P_th./(M.*cp);

p03 = p02;

%% 6. Nozzle Model

PR_critical = (2/(gamma+1))^(gamma/(gamma-1));

p_e = max(p_amb, p03*PR_critical);

T_e = T03.*(p_e/p03)^((gamma-1)/gamma);

v_e = sqrt(2*cp.*(T03-T_e));

rho_e = p_e./(R.*T_e);

Mach_e = v_e./sqrt(gamma.*R.*T_e);

A_e = M./(rho_e.*v_e);

D_e = sqrt(4.*A_e/pi);

%% 7. Thrust and Efficiency

F = M.*v_e + (p_e-p_amb).*A_e;

P_total = P_comp_el + P;

P_jet = 0.5.*M.*v_e.^2;

eta_jet = 100.*P_jet./P_total;

TPR = 1000.*F./P_total;

%% 8. Figure 1 - Power vs Temperature

figure('Name','Temperature Analysis');

plot(P_range,T03(1,:),'LineWidth',2);
hold on;

plot(P_range,T03(11,:),'LineWidth',2);
plot(P_range,T03(21,:),'LineWidth',2);

xlabel('Plasma Electrical Power [W]');
ylabel('Total Temperature [K]');

title('Effect of Plasma Power on Temperature');

legend('1 g/s','2 g/s','3 g/s', ...
       'Location','northwest');

grid on;

%% 9. Figure 2 - Power vs Thrust

figure('Name','Thrust Analysis');

plot(P_range,F(1,:),'LineWidth',2);
hold on;

plot(P_range,F(11,:),'LineWidth',2);
plot(P_range,F(21,:),'LineWidth',2);

xlabel('Plasma Electrical Power [W]');
ylabel('Thrust [N]');

title('Effect of Plasma Power on Thrust');

legend('1 g/s','2 g/s','3 g/s', ...
       'Location','northwest');

grid on;

%% 10. Figure 3 - Energy Efficiency

figure('Name','Efficiency Analysis');

plot(P_range,eta_jet(1,:),'LineWidth',2);
hold on;

plot(P_range,eta_jet(11,:),'LineWidth',2);
plot(P_range,eta_jet(21,:),'LineWidth',2);

xlabel('Plasma Electrical Power [W]');
ylabel('Jet Kinetic Efficiency [%]');

title('Effect of Plasma Power on Efficiency');

legend('1 g/s','2 g/s','3 g/s', ...
       'Location','northeast');

grid on;

%% 11. Figure 4 - Thrust-to-Power Ratio

figure('Name','Thrust-to-Power Analysis');

plot(P_range,TPR(1,:),'LineWidth',2);
hold on;

plot(P_range,TPR(11,:),'LineWidth',2);
plot(P_range,TPR(21,:),'LineWidth',2);

xlabel('Plasma Electrical Power [W]');
ylabel('Thrust-to-Power Ratio [N/kW]');

title('Thrust-to-Power Performance');

legend('1 g/s','2 g/s','3 g/s');

grid on;

%% 12. Figure 5 - 3D Thrust Surface

figure('Name','3D Thrust Surface');

surf(P,M*1000,F);

xlabel('Plasma Power [W]');
ylabel('Mass Flow Rate [g/s]');
zlabel('Thrust [N]');

title('Thrust Performance Surface');

colorbar;
shading interp;
grid on;
view(135,30);

%% 13. Figure 6 - Efficiency Contour

figure('Name','Efficiency Contour');

contourf(P,M*1000,eta_jet,20);

xlabel('Plasma Power [W]');
ylabel('Mass Flow Rate [g/s]');

title('Jet Kinetic Efficiency Map [%]');

colorbar;
grid on;

%% 14. Pressure Ratio Analysis

p02_PR = p_amb.*PR_range;

T02s_PR = T01.*PR_range.^((gamma-1)/gamma);

T02_PR = T01 + (T02s_PR-T01)./eta_c;

P_comp_PR = mdot_ref.*cp.* ...
            (T02_PR-T01)./eta_m;

T03_PR = T02_PR + ...
         eta_th*P_ref/(mdot_ref*cp);

p_e_PR = max(p_amb,p02_PR.*PR_critical);

T_e_PR = T03_PR.* ...
         (p_e_PR./p02_PR).^((gamma-1)/gamma);

v_e_PR = sqrt(2*cp.*(T03_PR-T_e_PR));

rho_e_PR = p_e_PR./(R.*T_e_PR);

A_e_PR = mdot_ref./(rho_e_PR.*v_e_PR);

F_PR = mdot_ref.*v_e_PR + ...
       (p_e_PR-p_amb).*A_e_PR;

P_total_PR = P_comp_PR+P_ref;

eta_PR = 100.*0.5.*mdot_ref.* ...
         v_e_PR.^2./P_total_PR;

%% 15. Figure 7 - Pressure Ratio vs Thrust

figure('Name','Pressure Ratio Analysis');

subplot(2,1,1);

plot(PR_range,F_PR,'LineWidth',2);

xlabel('Compressor Pressure Ratio');
ylabel('Thrust [N]');

title('Pressure Ratio vs Thrust');

grid on;

subplot(2,1,2);

plot(PR_range,eta_PR,'LineWidth',2);

xlabel('Compressor Pressure Ratio');
ylabel('Jet Kinetic Efficiency [%]');

title('Pressure Ratio vs Efficiency');

grid on;

%% 16. Reference Results

[~,i_mass] = min(abs(mdot_range-mdot_ref));
[~,i_power] = min(abs(P_range-P_ref));

fprintf('PARAMETRIC ANALYSIS\n');
fprintf('-----------------------------\n');

fprintf('Reference Power: %.2f W\n',P_ref);

fprintf('Mass Flow: %.2f g/s\n',mdot_ref*1000);

fprintf('Pressure Ratio: %.2f\n',PR_ref);

fprintf('Total Temperature: %.2f K\n', ...
        T03(i_mass,i_power));

fprintf('Exit Velocity: %.2f m/s\n', ...
        v_e(i_mass,i_power));

fprintf('Thrust: %.5f N\n', ...
        F(i_mass,i_power));

fprintf('Jet Efficiency: %.2f %%\n', ...
        eta_jet(i_mass,i_power));

fprintf('Thrust-to-Power: %.3f N/kW\n', ...
        TPR(i_mass,i_power));

fprintf('Required Nozzle Diameter: %.3f mm\n', ...
        D_e(i_mass,i_power)*1000);

%% 17. Export Results

Results = table(P(:),M(:)*1000,T03(:), ...
    T_e(:),v_e(:),Mach_e(:),F(:), ...
    P_total(:),eta_jet(:),TPR(:),D_e(:)*1000, ...
    'VariableNames', ...
    {'PlasmaPower_W','MassFlow_g_s', ...
    'TotalTemperature_K','ExitTemperature_K', ...
    'ExitVelocity_m_s','MachNumber','Thrust_N', ...
    'TotalPower_W','JetEfficiency_pct', ...
    'ThrustToPower_N_kW','NozzleDiameter_mm'});

writetable(Results,'Parametric_Results.csv');

fprintf('\nResults exported successfully.\n');
