
%% M13 - Fixed Geometry Optimization
% Equal geometry and equal total electrical power

clearvars;
clc;
close all;

%% 1. Fixed parameters

Ptotal = 375.8678;    % W
D = 7.989e-3;        % m
Ae = pi*D^2/4;

PRmin = 1.1;
PRmax = 1.8;
Tmax = 650;

alpha_range = 0:0.01:0.95;

N = length(alpha_range);

data = nan(N,12);

%% 2. Fixed geometry calculation

for i = 1:N

    alpha = alpha_range(i);

    residual = @(PR) ...
        areaResidual(PR,alpha,Ptotal,Ae);

    % Check if a solution exists
    if residual(PRmin)*residual(PRmax) > 0
        continue;
    end

    % Solve required compressor pressure ratio
    PR = fzero(residual,[PRmin PRmax]);

    [~,mdot,T03,ve,Mach] = ...
        engineModel(PR,alpha,Ptotal);

    % Temperature constraint
    if T03 > Tmax
        continue;
    end

    Pplasma = alpha*Ptotal;
    Pcomp = (1-alpha)*Ptotal;

    F = mdot*ve;

    Pjet = 0.5*mdot*ve^2;

    etaJet = 100*Pjet/Ptotal;

    TPR = 1000*F/Ptotal;

    data(i,:) = [
        alpha*100, ...
        PR, ...
        Pplasma, ...
        Pcomp, ...
        mdot*1000, ...
        T03, ...
        ve, ...
        Mach, ...
        D*1000, ...
        F, ...
        etaJet, ...
        TPR
    ];

end

%% 3. Remove infeasible designs

data = data(all(isfinite(data),2),:);

assert(~isempty(data), ...
    'No feasible designs found.');

Results = array2table(data, ...
    'VariableNames',{ ...
    'PlasmaShare_pct', ...
    'PressureRatio', ...
    'PlasmaPower_W', ...
    'CompressorPower_W', ...
    'MassFlow_g_s', ...
    'Temperature_K', ...
    'Velocity_m_s', ...
    'MachNumber', ...
    'NozzleDiameter_mm', ...
    'Thrust_N', ...
    'Efficiency_pct', ...
    'ThrustToPower_N_kW'});

writetable(Results, ...
    'Fixed_Geometry_Results.csv');

%% 4. Compare plasma OFF and ON

[~,idxOFF] = min(abs(Results.PlasmaShare_pct));

[~,idxON] = min(abs(Results.PlasmaShare_pct-34));

Comparison = Results([idxOFF idxON],:);

Comparison.Case = [
    "Plasma OFF"
    "Plasma ON"
];

Comparison = movevars(Comparison, ...
    'Case','Before',1);

disp('Equal geometry and equal power:');
disp(Comparison);

writetable(Comparison, ...
    'Fixed_Geometry_Comparison.csv');

%% 5. Maximum thrust

[~,idxBest] = max(Results.Thrust_N);

disp('Best fixed geometry design:');
disp(Results(idxBest,:));

%% 6. Optimization graphs

figure('Name','Fixed Geometry Optimization');

tiledlayout(2,3);

nexttile;
plot(Results.PlasmaPower_W, ...
    Results.Thrust_N,'LineWidth',2);
xlabel('Plasma Power [W]');
ylabel('Thrust [N]');
grid on;

nexttile;
plot(Results.PlasmaPower_W, ...
    Results.Efficiency_pct,'LineWidth',2);
xlabel('Plasma Power [W]');
ylabel('Efficiency [%]');
grid on;

nexttile;
plot(Results.PlasmaPower_W, ...
    Results.MassFlow_g_s,'LineWidth',2);
xlabel('Plasma Power [W]');
ylabel('Mass Flow [g/s]');
grid on;

nexttile;
plot(Results.PlasmaPower_W, ...
    Results.Velocity_m_s,'LineWidth',2);
xlabel('Plasma Power [W]');
ylabel('Exit Velocity [m/s]');
grid on;

nexttile;
plot(Results.PlasmaPower_W, ...
    Results.PressureRatio,'LineWidth',2);
xlabel('Plasma Power [W]');
ylabel('Pressure Ratio');
grid on;

nexttile;
plot(Results.PlasmaPower_W, ...
    Results.Temperature_K,'LineWidth',2);
xlabel('Plasma Power [W]');
ylabel('Temperature [K]');
grid on;

sgtitle('Equal Power - Fixed Nozzle Geometry');

%% 7. Direct thrust comparison

figure('Name','Plasma OFF vs ON');

bar(Comparison.Thrust_N);

xticklabels({'Plasma OFF','Plasma ON'});
ylabel('Thrust [N]');

title('Equal Geometry and Electrical Power');
grid on;

%% Local functions

function e = areaResidual(PR,alpha,Ptotal,Ae)

    Arequired = engineModel(PR,alpha,Ptotal);

    e = Arequired-Ae;

end

function [Arequired,mdot,T03,ve,Mach] = ...
    engineModel(PR,alpha,Ptotal)

    T01 = 300;
    pamb = 101325;

    cp = 1005;
    gamma = 1.4;
    R = 287;

    eta_c = 0.75;
    eta_m = 0.90;
    eta_th = 0.60;

    Pplasma = alpha*Ptotal;
    Pcomp = (1-alpha)*Ptotal;

    T02 = T01*(1+ ...
        (PR^((gamma-1)/gamma)-1)/eta_c);

    p03 = pamb*PR;

    mdot = Pcomp*eta_m/ ...
        (cp*(T02-T01));

    T03 = T02+ ...
        eta_th*Pplasma/(mdot*cp);

    Te = T03*(pamb/p03)^ ...
        ((gamma-1)/gamma);

    ve = sqrt(2*cp*(T03-Te));

    rho_e = pamb/(R*Te);

    Mach = ve/sqrt(gamma*R*Te);

    Arequired = mdot/(rho_e*ve);

end
