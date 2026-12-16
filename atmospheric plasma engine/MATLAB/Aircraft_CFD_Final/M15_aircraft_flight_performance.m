%% M15 - Preliminary Aircraft Flight Performance
% Uses M13 reference cases and the M14 ideal scaling assumption.
% Screening model only; not an aircraft design or flight validation.
clearvars; clc; close all;

%% 1. Reference data from M13
Ref = readtable('Fixed_Geometry_Comparison.csv','TextType','string');
P_ref_kW = 375.8678/1000;
caseNames = ["Plasma OFF"; "Plasma ON"];
assert(all(ismember(caseNames,Ref.Case)), 'Missing M13 reference cases.');
[~,ix] = ismember(caseNames,Ref.Case);
Ref = Ref(ix,:);
TPR = Ref.Thrust_N/P_ref_kW; % N/kW, static
ve = Ref.Velocity_m_s;      % m/s

%% 2. Assumed generic two-seat aircraft (not a specific aircraft)
m = 600;           % kg, total aircraft mass INCLUDING battery
rho = 1.225;       % kg/m^3, sea level
g = 9.81;          % m/s^2
S = 10;            % m^2
CLmax = 1.5;
CD0 = 0.03;
K = 0.05;          % induced drag factor
mu = 0.025;        % rolling resistance coefficient
Vcruise = 45;      % m/s
cruiseHours = 0.5;
packWhkg = 200;    % assumed battery pack specific energy
usable = 0.8;      % usable fraction of nominal capacity
runwayTarget = 300; % m, illustrative ground-roll target
W = m*g;
Vs = sqrt(2*W/(rho*S*CLmax));
Vlo = 1.2*Vs;
CLroll = 2*W/(rho*S*Vlo^2); % constant roll CL, L=W at lift-off
fprintf('Stall speed: %.2f m/s (%.1f km/h)\n',Vs,Vs*3.6);
fprintf('Lift-off target: %.2f m/s (%.1f km/h)\n',Vlo,Vlo*3.6);

%% 3. Ground roll forces and integration
V = linspace(0,Vlo,4001)';
q = 0.5*rho*V.^2;
L = q*S*CLroll;
D = q*S*(CD0+K*CLroll^2);
Resistance = D+mu*max(W-L,0);
Power_kW = [50;100;150;250;500];
Ground = table();
Cruise = table();

for j = 1:2
    % Frozen exit speed and mass-flow per kW; neglect ram recovery,
    % geometry/throttle effects and intake losses. pe=pamb assumed.
    beta = TPR(j)*(1-V/ve(j)); % net thrust per kW at speed V
    Pthreshold = max(Resistance./beta);
    N = numel(Power_kW);
    distance = inf(N,1); time = inf(N,1); energy = inf(N,1);
    Fstatic = Power_kW*TPR(j);
    F_liftoff = Power_kW*beta(end);
    reachable = false(N,1);
    for i = 1:N
        a = (Power_kW(i)*beta-Resistance)/m;
        if all(a>0)
            reachable(i) = true;
            distance(i) = trapz(V,V./a);
            time(i) = trapz(V,1./a);
            energy(i) = Power_kW(i)*time(i)/3600;
        end
    end
    Block = table(repmat(caseNames(j),N,1),Power_kW,Fstatic,...
        F_liftoff,reachable,distance,time,energy, ...
        'VariableNames',{'Case','Power_kW','StaticThrust_N', ...
        'LiftOffThrust_N','LiftOffReachable','GroundRoll_m', ...
        'GroundRollTime_s','GroundRollEnergy_kWh'});
    Ground = [Ground;Block];

    %% 4. Required power for an illustrative ground-roll target
    fun = @(P) trapz(V,m*V./(P*beta-Resistance))-runwayTarget;
    lo = Pthreshold*(1+1e-5);
    hi = max(1000,2*lo);
    if fun(lo)>0 && fun(hi)<0
        P300 = fzero(fun,[lo hi]);
    else
        P300 = NaN;
    end

    %% 5. Steady level cruise (ideal equivalent power)
    qc = 0.5*rho*Vcruise^2;
    CLc = W/(qc*S);
    assert(CLc<=CLmax,'Cruise speed below stall threshold.');
    Dc = qc*S*(CD0+K*CLc^2);
    Pc = Dc/(TPR(j)*(1-Vcruise/ve(j)));
    Euse = Pc*cruiseHours;
    Epack = Euse/usable;
    mbat = Epack*1000/packWhkg;
    Row = table(caseNames(j),Pthreshold,P300,Vcruise,Dc,Pc,Euse,Epack,mbat, ...
        100*mbat/m,m-mbat, ...
        'VariableNames',{'Case','AccelerationThreshold_kW', ...
        'PowerForTargetRoll_kW','CruiseSpeed_m_s','CruiseDrag_N', ...
        'CruisePower_kW','CruiseEnergy_kWh','BatteryNominal_kWh', ...
        'BatteryMass_kg','BatteryMass_pct','RemainingMass_kg'});
    Cruise = [Cruise;Row];
end

%% 6. Export results
fprintf('\nGround roll (Inf = target speed not reachable):\n');
disp(Ground);
fprintf('\nCruise and battery screening (cruise only):\n');
disp(Cruise);
writetable(Ground,'Aircraft_Ground_Roll_Results.csv');
writetable(Cruise,'Aircraft_Cruise_Battery_Results.csv');

%% 7. Figures
figure('Name','M15 - Aircraft Flight Screening');
tiledlayout(2,2);
nexttile; hold on;
for j=1:2
    plot(V,250*TPR(j)*(1-V/ve(j)),'LineWidth',2);
end
plot(V,Resistance,'k--','LineWidth',2);
xlabel('Aircraft speed [m/s]'); ylabel('Force [N]');
title('Net thrust at 250 kW');
legend('Plasma OFF','Plasma ON','Ground resistance','Location','best'); grid on;
nexttile; hold on;
for j=1:2
    B=Ground(Ground.Case==caseNames(j) & Ground.LiftOffReachable,:);
    plot(B.Power_kW,B.GroundRoll_m,'-o','LineWidth',2);
end
yline(runwayTarget,'--','Target');
xlabel('Electrical power [kW]'); ylabel('Ground roll [m]');
title('Estimated ground roll'); legend('Plasma OFF','Plasma ON','Location','best'); grid on;
nexttile;
bar(categorical(caseNames,caseNames),Cruise.CruisePower_kW);
ylabel('Electrical power [kW]'); title('Level cruise at 45 m/s'); grid on;
nexttile;
bar(categorical(caseNames,caseNames),Cruise.BatteryMass_kg);
yline(m,'--','Total aircraft mass'); ylabel('Battery mass [kg]');
title('30 min cruise only'); grid on;
sgtitle('Generic 600 kg Aircraft - Preliminary Estimates');
