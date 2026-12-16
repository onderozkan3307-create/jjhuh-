
%% Atmospheric Plasma Jet Engine
% Stage 2 - Compressor Model

clear;
clc;
close all;

%% 1. Ambient Conditions

T01 = 300;           % Inlet total temperature [K]
p01 = 101325;        % Inlet total pressure [Pa]

%% 2. Air Properties

cp = 1005;           % Specific heat [J/kg.K]
gamma = 1.4;         % Specific heat ratio
R = 287;             % Gas constant [J/kg.K]

%% 3. Compressor Parameters

mdot = 0.001;        % Mass flow rate [kg/s]
PR = 1.2;            % Compressor pressure ratio
eta_c = 0.75;       % Isentropic efficiency
eta_m = 0.90;       % Electric motor efficiency

%% 4. Compressor Calculations

% Outlet total pressure
p02 = p01 * PR;

% Ideal outlet total temperature
T02s = T01 * PR^((gamma-1)/gamma);

% Actual outlet total temperature
T02 = T01 + (T02s-T01)/eta_c;

% Temperature rise
delta_T = T02-T01;

% Compressor shaft power
P_comp = mdot*cp*delta_T;

% Compressor electrical power
P_comp_el = P_comp/eta_m;

% Electric motor power loss
P_motor_loss = P_comp_el-P_comp;

%% 5. Display Results

fprintf('COMPRESSOR MODEL\n');
fprintf('--------------------------\n');

fprintf('Pressure Ratio: %.2f\n', PR);
fprintf('Inlet Pressure: %.2f Pa\n', p01);
fprintf('Outlet Pressure: %.2f Pa\n', p02);

fprintf('Inlet Temperature: %.2f K\n', T01);
fprintf('Ideal Outlet Temperature: %.2f K\n', T02s);
fprintf('Actual Outlet Temperature: %.2f K\n', T02);

fprintf('Temperature Rise: %.2f K\n', delta_T);

fprintf('Compressor Shaft Power: %.2f W\n', P_comp);
fprintf('Compressor Electrical Power: %.2f W\n', P_comp_el);
fprintf('Electric Motor Loss: %.2f W\n', P_motor_loss);
