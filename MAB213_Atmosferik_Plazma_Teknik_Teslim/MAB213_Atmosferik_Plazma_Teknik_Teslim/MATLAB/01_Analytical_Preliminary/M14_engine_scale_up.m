
%% M14 - Plasma Engine Scale-Up Analysis

clearvars;
clc;
close all;

%% 1. Import M13 reference results

Ref = readtable('Fixed_Geometry_Comparison.csv');

P_ref = 375.8678;

%% 2. Power levels

Power_W = [
    P_ref
    1000
    5000
    10000
    50000
    100000
    250000
    500000
    1000000
];

N = length(Power_W);

%% 3. Scaling calculations

Results = table();

for j = 1:height(Ref)

    k = Power_W / P_ref;

    Case = repmat(string(Ref.Case(j)),N,1);

    Pplasma = Ref.PlasmaPower_W(j).*k;

    Pcomp = Ref.CompressorPower_W(j).*k;

    mdot = Ref.MassFlow_g_s(j).*k/1000;

    F = Ref.Thrust_N(j).*k;

    D = Ref.NozzleDiameter_mm(j).*sqrt(k);

    % Equivalent chamber diameter
    Dchamber = 10.*sqrt(k);

    T = repmat(Ref.Temperature_K(j),N,1);

    ve = repmat(Ref.Velocity_m_s(j),N,1);

    PR = repmat(Ref.PressureRatio(j),N,1);

    etaJet = repmat(Ref.Efficiency_pct(j),N,1);

    TPR = 1000.*F./Power_W;

    Pjet = 0.5.*mdot.*ve.^2;

    Block = table( ...
        Case, ...
        Power_W./1000, ...
        Pplasma./1000, ...
        Pcomp./1000, ...
        PR, ...
        mdot, ...
        T, ...
        ve, ...
        D, ...
        Dchamber, ...
        F, ...
        Pjet./1000, ...
        etaJet, ...
        TPR, ...
        'VariableNames',{ ...
        'Case', ...
        'TotalPower_kW', ...
        'PlasmaPower_kW', ...
        'CompressorPower_kW', ...
        'PressureRatio', ...
        'MassFlow_kg_s', ...
        'ChamberTemperature_K', ...
        'ExitVelocity_m_s', ...
        'NozzleDiameter_mm', ...
        'ChamberDiameter_mm', ...
        'Thrust_N', ...
        'JetPower_kW', ...
        'Efficiency_pct', ...
        'ThrustToPower_N_kW'});

    Results = [Results; Block];

end

%% 4. Export results

disp(Results);

writetable(Results,'Engine_Scale_Up_Results.csv');

%% 5. Separate OFF and ON cases

OFF = Results(Results.Case == "Plasma OFF",:);

ON = Results(Results.Case == "Plasma ON",:);

%% 6. Main scale-up graphs

figure('Name','Engine Scale-Up Analysis');

tiledlayout(2,3);

% Thrust
nexttile;

loglog(OFF.TotalPower_kW,OFF.Thrust_N, ...
    '-o','LineWidth',2);

hold on;

loglog(ON.TotalPower_kW,ON.Thrust_N, ...
    '-s','LineWidth',2);

xlabel('Electrical Power [kW]');
ylabel('Static Thrust [N]');
title('Power vs Thrust');
legend('Plasma OFF','Plasma ON');
grid on;

% Mass flow
nexttile;

loglog(OFF.TotalPower_kW,OFF.MassFlow_kg_s, ...
    '-o','LineWidth',2);

hold on;

loglog(ON.TotalPower_kW,ON.MassFlow_kg_s, ...
    '-s','LineWidth',2);

xlabel('Electrical Power [kW]');
ylabel('Mass Flow [kg/s]');
title('Power vs Mass Flow');
legend('Plasma OFF','Plasma ON');
grid on;

% Nozzle diameter
nexttile;

loglog(ON.TotalPower_kW, ...
    ON.NozzleDiameter_mm, ...
    '-o','LineWidth',2);

xlabel('Electrical Power [kW]');
ylabel('Nozzle Diameter [mm]');
title('Equivalent Nozzle Diameter');
grid on;

% Chamber diameter
nexttile;

loglog(ON.TotalPower_kW, ...
    ON.ChamberDiameter_mm, ...
    '-o','LineWidth',2);

xlabel('Electrical Power [kW]');
ylabel('Chamber Diameter [mm]');
title('Equivalent Chamber Diameter');
grid on;

% Efficiency
nexttile;

semilogx(OFF.TotalPower_kW, ...
    OFF.Efficiency_pct,'-o','LineWidth',2);

hold on;

semilogx(ON.TotalPower_kW, ...
    ON.Efficiency_pct,'-s','LineWidth',2);

xlabel('Electrical Power [kW]');
ylabel('Jet Kinetic Efficiency [%]');
title('Assumed Efficiency');
legend('Plasma OFF','Plasma ON');
grid on;

% Thrust to power ratio
nexttile;

semilogx(OFF.TotalPower_kW, ...
    OFF.ThrustToPower_N_kW,'-o','LineWidth',2);

hold on;

semilogx(ON.TotalPower_kW, ...
    ON.ThrustToPower_N_kW,'-s','LineWidth',2);

xlabel('Electrical Power [kW]');
ylabel('Thrust to Power [N/kW]');
title('Specific Static Thrust');
legend('Plasma OFF','Plasma ON');
grid on;

sgtitle('Ideal Atmospheric Plasma Engine Scale-Up');

%% 7. Human-sized aircraft power levels

AircraftCases = Results( ...
    Results.TotalPower_kW >= 50,:);

disp('Aircraft-scale theoretical results:');
disp(AircraftCases);

writetable(AircraftCases, ...
    'Aircraft_Scale_Results.csv');

%% 8. Required power for target thrust

TargetThrust = [100;500;1000;1500;3000;5000];

TPR_OFF = OFF.ThrustToPower_N_kW(1);
TPR_ON = ON.ThrustToPower_N_kW(1);

RequiredPower_OFF = TargetThrust./TPR_OFF;
RequiredPower_ON = TargetThrust./TPR_ON;

PowerRequirements = table( ...
    TargetThrust, ...
    RequiredPower_OFF, ...
    RequiredPower_ON, ...
    'VariableNames',{ ...
    'TargetStaticThrust_N', ...
    'PlasmaOFF_Power_kW', ...
    'PlasmaON_Power_kW'});

disp('Required electrical power:');
disp(PowerRequirements);

writetable(PowerRequirements, ...
    'Aircraft_Power_Requirements.csv');

%% 9. Required electrical power comparison

figure('Name','Aircraft Power Requirements');

bar(TargetThrust, ...
    [RequiredPower_OFF RequiredPower_ON]);

xlabel('Target Static Thrust [N]');
ylabel('Required Electrical Power [kW]');
title('Required Power for Target Thrust');
legend('Plasma OFF','Plasma ON');
grid on;
