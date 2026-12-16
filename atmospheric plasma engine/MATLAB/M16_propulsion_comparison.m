%% M16 - Electric Propeller vs Electrothermal Jet
% Same generic aircraft and mission as M15; preliminary screening only.
clearvars; clc; close all;

%% 1. M15 results and identical aircraft assumptions
C = readtable('Aircraft_Cruise_Battery_Results.csv','TextType','string');
G = readtable('Aircraft_Ground_Roll_Results.csv','TextType','string');
cases = ["Plasma OFF";"Plasma ON"];
[ok,ix] = ismember(cases,C.Case);
assert(all(ok),'Missing M15 cruise cases.');
C = C(ix,:);
m = 600; rho = 1.225; g = 9.81; S = 10;
CLmax = 1.5; CD0 = 0.03; K = 0.05; mu = 0.025;
Vc = 45; hoursCruise = 0.5; packWhkg = 200; usable = 0.8;
rollTarget = 300;
W = m*g;
Vs = sqrt(2*W/(rho*S*CLmax)); Vlo = 1.2*Vs;
CLroll = CLmax/1.2^2;
V = linspace(0,Vlo,4001)';
q = 0.5*rho*V.^2;
resistance = q*S*(CD0+K*CLroll^2) + mu*max(W-q*S*CLroll,0);
qc = 0.5*rho*Vc^2;
Dc = qc*S*(CD0+K*(W/(qc*S))^2);
assert(all(abs(C.CruiseDrag_N-Dc)<0.1), 'M15 aircraft assumptions differ.');
assert(all(abs(C.CruiseSpeed_m_s-Vc)<0.01),'M15 cruise speed differs.');

%% 2. Assumed propeller and lumped loss factors
Dprop = 1.7; A = pi*Dprop^2/4;
etaMotor = 0.90;
etaDisk = 0.85; % fraction of shaft power available to ideal disk model
eta = etaMotor*etaDisk;
B = 2*rho*A;
% Momentum theory: F = B*u*(V+u); P_ideal = F*(V+u).
% No blade geometry, RPM, motor torque limit or actual prop map.

%% 3. Propeller ground-roll estimates
Power_kW = [30;40;50;60;75;100];
N = numel(Power_kW);
Fstatic = zeros(N,1); Flo = Fstatic;
s = inf(N,1); time = s; E = s;
for i=1:N
    F = propThrust(Power_kW(i),V,B,eta);
    Fstatic(i)=F(1); Flo(i)=F(end);
    a = (F-resistance)/m;
    if all(a>0)
        s(i)=trapz(V,V./a);
        time(i)=trapz(V,1./a);
        E(i)=Power_kW(i)*time(i)/3600;
    end
end
PropGround = table(Power_kW,Fstatic,Flo,isfinite(s),s,time,E,...
    'VariableNames',{'Power_kW','StaticThrust_N','LiftOffThrust_N',...
    'LiftOffReachable','GroundRoll_m','GroundRollTime_s','GroundRollEnergy_kWh'});
Pthreshold = max(propPower(resistance,V,B,eta));
fun = @(P) rollDistance(P,V,resistance,m,B,eta)-rollTarget;
lo = Pthreshold*(1+1e-5); hi=100;
assert(fun(lo)>0 && fun(hi)<0,'Target roll not bracketed in assumed range.');
P300 = fzero(fun,[lo hi]);

%% 4. Cruise power and battery (same as M15)
Pc = propPower(Dc,Vc,B,eta);
Euse = Pc*hoursCruise; Epack = Euse/usable;
mbat = 1000*Epack/packWhkg;
Case = [cases;"Electric Propeller"];
PowerForTargetRoll_kW = [C.PowerForTargetRoll_kW;P300];
CruisePower_kW = [C.CruisePower_kW;Pc];
CruiseEnergy_kWh = [C.CruiseEnergy_kWh;Euse];
BatteryNominal_kWh = [C.BatteryNominal_kWh;Epack];
BatteryMass_kg = [C.BatteryMass_kg;mbat];
RemainingMass_kg = m-BatteryMass_kg;
% Same useful propulsive power F*V for all systems in level cruise.
UsefulEfficiency_pct = 100*Dc*Vc./(1000*CruisePower_kW);
Comparison = table(Case,PowerForTargetRoll_kW,CruisePower_kW,...
    CruiseEnergy_kWh,BatteryNominal_kWh,BatteryMass_kg,...
    RemainingMass_kg,UsefulEfficiency_pct);
disp('Propeller ground roll:'); disp(PropGround);
disp('Three-system comparison:'); disp(Comparison);
writetable(PropGround,'Propeller_Ground_Roll_Results.csv');
writetable(Comparison,'Three_Propulsion_Systems_Comparison.csv');

%% 5. Comparison figures
figure('Name','M16 - Three Propulsion Systems');
tiledlayout(2,2);
labels = categorical(Case,Case);
nexttile; hold on;
for j=1:2
    J=G(G.Case==cases(j) & isfinite(G.GroundRoll_m),:);
    semilogx(J.Power_kW,J.GroundRoll_m,'-o','LineWidth',2);
end
semilogx(PropGround.Power_kW,PropGround.GroundRoll_m,'-s','LineWidth',2);
set(gca,'XScale','log');
yline(rollTarget,'--','300 m target','HandleVisibility','off');
xlabel('Electrical power [kW]'); ylabel('Ground roll [m]');
legend(Case,'Location','best'); title('Ground roll screening'); grid on;
nexttile; bar(labels,PowerForTargetRoll_kW); ylabel('Electrical power [kW]');
title('Power for 300 m ground roll'); grid on;
nexttile; bar(labels,CruisePower_kW); ylabel('Electrical power [kW]');
title('Level cruise at 45 m/s'); grid on;
nexttile; bar(labels,BatteryMass_kg); ylabel('Battery mass [kg]');
yline(m,'--','Aircraft mass'); title('30 min cruise only'); grid on;
sgtitle('Same 600 kg Aircraft - Preliminary Comparison');

%% Local functions
function F = propThrust(PkW,V,B,eta)
    P = eta*PkW*1000;
    lo = zeros(size(V)); hi = lo+(P/B)^(1/3);
    for k=1:50
        u=(lo+hi)/2;
        below=B*u.*(V+u).^2<P;
        lo(below)=u(below); hi(~below)=u(~below);
    end
    u=(lo+hi)/2;
    F=B*u.*(V+u);
end
function PkW = propPower(F,V,B,eta)
    u=2*(F/B)./(sqrt(V.^2+4*F/B)+V);
    PkW=F.*(V+u)/(eta*1000);
end
function s = rollDistance(P,V,resistance,m,B,eta)
    a=(propThrust(P,V,B,eta)-resistance)/m;
    if any(a<=0), s=Inf; else, s=trapz(V,V./a); end
end
