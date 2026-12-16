
%% Atmospheric Plasma Jet Engine
% Stage 1 - Thermodynamic Model

clear;
clc;
close all;

%% 1. Ambient Conditions

T01 = 300;          % Inlet total temperature [K]
p_amb = 101325;     % Ambient pressure [Pa]

%% 2. Air Properties

R = 287;           % Gas constant [J/kg.K]
cp = 1005;         % Specific heat [J/kg.K]
gamma = 1.4;       % Specific heat ratio

%% 3. Engine Parameters

P_el = 400;        % Electrical power [W]
mdot = 0.001;      % Mass flow rate [kg/s]
eta_th = 0.60;     % Net thermal energy fraction

%% 4. Energy Balance

P_th = eta_th * P_el;

P_loss = P_el - P_th;

delta_T = P_th / (mdot * cp);

T02 = T01 + delta_T;

T02_C = T02 - 273.15;

%% 5. Display Results

fprintf('ATMOSPHERIC PLASMA ENGINE\n');
fprintf('-------------------------\n');

fprintf('Electrical Power: %.2f W\n', P_el);
fprintf('Thermal Power: %.2f W\n', P_th);
fprintf('Power Loss: %.2f W\n', P_loss);
fprintf('Temperature Rise: %.2f K\n', delta_T);
fprintf('Outlet Total Temperature: %.2f K\n', T02);
fprintf('Outlet Total Temperature: %.2f C\n', T02_C);
