
%% Atmospheric Plasma Jet Engine
% Stage 4 - Thrust Model

clear;
clc;
close all;

%% 1. Ambient Conditions

T01 = 300;          % Inlet temperature [K]
p_amb = 101325;     % Ambient pressure [Pa]
p01 = p_amb;

v_inf = 0;          % Flight velocity [m/s]

%% 2. Air Properties

cp = 1005;          % Specific heat [J/kg.K]
gamma = 1.4;        % Specific heat ratio
R = 287;            % Gas constant [J/kg.K]

%% 3. Compressor Parameters

mdot = 0.001;       % Mass flow rate [kg/s]
PR = 1.2;           % Compressor pressure ratio
eta_c = 0.75;       % Compressor efficiency
eta_m = 0.90;       % Electric motor efficiency

%% 4. Compressor Model

p02 = p01 * PR;

T02s = T01 * PR^((gamma-1)/gamma);

T02 = T01 + (T02s-T01)/eta_c;

P_comp = mdot*cp*(T02-T01);

P_comp_el = P_comp/eta_m;

%% 5. Plasma Parameters

P_el = [0, 400];    % Plasma OFF and ON [W]

eta_th = 0.60;

P_th = eta_th .* P_el;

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

% Exit temperature
T_e = T03.*(p_e/p03)^((gamma-1)/gamma);

% Exit velocity
v_e = sqrt(2*cp.*(T03-T_e));

% Exit density
rho_e = p_e./(R.*T_e);

% Required nozzle exit area
A_e = mdot./(rho_e.*v_e);

% Equivalent nozzle exit diameter
D_e = sqrt(4.*A_e/pi);

%% 7. Thrust Calculations

F_momentum = mdot.*(v_e-v_inf);

F_pressure = (p_e-p_amb).*A_e;

F_total = F_momentum + F_pressure;

F_off = F_total(1);

F_on = F_total(2);

F_extra = F_on-F_off;

F_increase = (F_extra/F_off)*100;

%% 8. Total Electrical Power

P_total = P_comp_el + P_el;

%% 9. Display Results

fprintf('PLASMA ENGINE THRUST MODEL\n');
fprintf('-----------------------------\n');

fprintf('Compressor Electrical Power: %.2f W\n', ...
    P_comp_el);

fprintf('\nPLASMA OFF\n');

fprintf('Exit Velocity: %.2f m/s\n', v_e(1));
fprintf('Thrust: %.5f N\n', F_off);
fprintf('Required Exit Diameter: %.3f mm\n', ...
    D_e(1)*1000);
fprintf('Total Power: %.2f W\n', P_total(1));

fprintf('\nPLASMA ON\n');

fprintf('Exit Velocity: %.2f m/s\n', v_e(2));
fprintf('Thrust: %.5f N\n', F_on);
fprintf('Required Exit Diameter: %.3f mm\n', ...
    D_e(2)*1000);
fprintf('Total Power: %.2f W\n', P_total(2));

fprintf('\nCOMPARISON\n');

fprintf('Additional Thrust: %.5f N\n', F_extra);

fprintf('Thrust Increase: %.2f %%\n', F_increase);

%% 10. Thrust Comparison Plot

figure;

bar(F_total, 'FaceColor', [0.2 0.5 0.8]);

xticks([1 2]);

xticklabels({'Plasma OFF','Plasma ON'});

ylabel('Thrust [N]');

title('Thrust Comparison');

grid on;

%% 11. Electrical Power Comparison Plot

figure;

bar(P_total, 'FaceColor', [0.85 0.4 0.2]);

xticks([1 2]);

xticklabels({'Plasma OFF','Plasma ON'});

ylabel('Electrical Power [W]');

title('Electrical Power Consumption');

grid on;
