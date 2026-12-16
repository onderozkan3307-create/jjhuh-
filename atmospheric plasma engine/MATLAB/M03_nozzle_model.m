
%% Atmospheric Plasma Jet Engine
% Stage 3 - Nozzle Model

clear;
clc;
close all;

%% 1. Ambient Conditions

T01 = 300;            % Inlet temperature [K]
p_amb = 101325;       % Ambient pressure [Pa]
p01 = p_amb;

%% 2. Air Properties

cp = 1005;            % Specific heat [J/kg.K]
gamma = 1.4;          % Specific heat ratio
R = 287;              % Gas constant [J/kg.K]

%% 3. Compressor Parameters

mdot = 0.001;         % Mass flow rate [kg/s]
PR = 1.2;             % Compressor pressure ratio
eta_c = 0.75;         % Compressor efficiency

%% 4. Compressor Calculations

p02 = p01 * PR;

T02s = T01 * PR^((gamma-1)/gamma);

T02 = T01 + (T02s-T01)/eta_c;

%% 5. Plasma Chamber

P_el = 400;           % Electrical power [W]
eta_th = 0.60;        % Net thermal energy fraction

P_th = eta_th * P_el;

T03 = T02 + P_th/(mdot*cp);

% Neglect total pressure losses
p03 = p02;

%% 6. Nozzle Pressure Ratio

PR_critical = (2/(gamma+1))^(gamma/(gamma-1));

PR_actual = p_amb/p03;

%% 7. Flow Regime

if PR_actual <= PR_critical

    p_e = p03 * PR_critical;
    flow_regime = 'Choked flow';

else

    p_e = p_amb;
    flow_regime = 'Unchoked flow';

end

%% 8. Nozzle Calculations

% Exit static temperature
T_e = T03*(p_e/p03)^((gamma-1)/gamma);

% Exit velocity
v_e = sqrt(2*cp*(T03-T_e));

% Local speed of sound
a_e = sqrt(gamma*R*T_e);

% Mach number
Mach_e = v_e/a_e;

% Exit density
rho_e = p_e/(R*T_e);

%% 9. Display Results

fprintf('NOZZLE MODEL\n');
fprintf('-----------------------------\n');

fprintf('Inlet Total Temperature: %.2f K\n', T03);
fprintf('Inlet Total Pressure: %.2f Pa\n', p03);

fprintf('Critical Pressure Ratio: %.4f\n', PR_critical);
fprintf('Actual Pressure Ratio: %.4f\n', PR_actual);

fprintf('Flow Regime: %s\n', flow_regime);

fprintf('Exit Pressure: %.2f Pa\n', p_e);
fprintf('Exit Temperature: %.2f K\n', T_e);
fprintf('Exit Velocity: %.2f m/s\n', v_e);

fprintf('Speed of Sound: %.2f m/s\n', a_e);
fprintf('Exit Mach Number: %.4f\n', Mach_e);
fprintf('Exit Density: %.4f kg/m^3\n', rho_e);
