%% M18 - Three-system aircraft flight dynamics
% 2D point-mass screening, NOT flight validation or a 6-DOF model.
% Uses the same generic aircraft and propulsion assumptions as M15/M16.
clearvars; clc; close all;

%% 1. Import previous results
Ref = readtable('Fixed_Geometry_Comparison.csv','TextType','string');
Comp = readtable('Three_Propulsion_Systems_Comparison.csv','TextType','string');
cases = ["Plasma OFF";"Plasma ON";"Electric Propeller"];
[ok,ix] = ismember(cases,Comp.Case);
assert(all(ok),'Missing M16 comparison cases.'); Comp=Comp(ix,:);
[ok,ix] = ismember(cases(1:2),Ref.Case);
assert(all(ok),'Missing M13 reference cases.'); Ref=Ref(ix,:);

%% 2. Generic aircraft and flight scenario
p.m=600; p.g=9.81; p.rho=1.225; p.S=10;
p.CLmax=1.5; p.CD0=0.03; p.K=0.05; p.mu=0.025;
p.W=p.m*p.g; p.Vc=45; p.hTarget=150;
p.gammaMax=3*pi/180; p.tauGamma=3; p.tauV=12;
p.eta=0.90*0.85; p.B=2*p.rho*pi*1.7^2/4;
p.Vs=sqrt(2*p.W/(p.rho*p.S*p.CLmax)); p.Vlo=1.2*p.Vs;
p.CLroll=p.CLmax/1.2^2;
p.TPR=Ref.Thrust_N/(375.8678/1000); p.ve=Ref.Velocity_m_s;
p.packWhkg=200; p.usable=0.8;
transition=180; cruiseTime=1800;
Flights=cell(3,1); Summary=table();

%% 3. Solve ground and airborne equations for each propulsion system
for j=1:3
    Pmax=Comp.PowerForTargetRoll_kW(j);
    opts=odeset('RelTol',1e-7,'AbsTol',1e-8,'MaxStep',0.5,...
        'Events',@(t,y) liftEvent(t,y,p));
    % Ground state: distance [m], speed [m/s], used energy [kWh]
    [tg,yg,te,ye]=ode45(@(t,y) groundRhs(t,y,j,Pmax,p),[0 180], [0;0;0],opts);
    assert(~isempty(te),'Lift-off target not reached: %s',char(cases(j)));
    % Air state: x [m], altitude [m], speed [m/s], path angle [rad], energy [kWh]
    z0=[ye(end,1);0;ye(end,2);0;ye(end,3)];
    optsAir=odeset('RelTol',1e-7,'AbsTol',1e-8,'MaxStep',1);
    [ta,za]=ode45(@(t,z) airRhs(t,z,j,Pmax,p),[0 transition+cruiseTime],z0,optsAir);
    assert(all(za(:,3)>0) && all(za(:,2)>-0.01),'Invalid airborne trajectory.');
    assert(all(za(:,3)>=p.Vs),'Trajectory below assumed level stall speed.');
    % Resample for plots and subsequent animation; include exact phase boundaries
    tG=unique([0:0.1:tg(end),tg(end)])';
    g=interp1(tg,yg,tG,'pchip');
    tA=unique([0:0.5:ta(end),transition,ta(end)])';
    a=interp1(ta,za,tA,'pchip');
    ng=numel(tG); na=numel(tA);
    t=[tG;tg(end)+tA(2:end)];
    x=[g(:,1);a(2:end,1)]; h=[zeros(ng,1);a(2:end,2)];
    V=[g(:,2);a(2:end,3)]; gam=[zeros(ng,1);a(2:end,4)];
    E=[g(:,3);a(2:end,5)];
    phase=[repmat("Ground roll",ng,1);repmat("Climb / transition",na-1,1)];
    phase(t>=tg(end)+transition)="Cruise window";
    nn=numel(t); thrust=zeros(nn,1); drag=thrust; lift=thrust; power=thrust; accel=thrust;
    for i=1:ng
        [~,thrust(i),drag(i),lift(i),power(i),accel(i)]=groundRhs(t(i),g(i,:)',j,Pmax,p);
    end
    for i=2:na
        k=ng+i-1;
        [~,thrust(k),drag(k),lift(k),power(k),accel(k)]=airRhs(tA(i),a(i,:)',j,Pmax,p);
    end
    % Compare against the cruise-only pack sized in M16. Negative SOC is a deficit,
    % not a claim that an empty battery can continue powering the aircraft.
    SOC=100*(1-E/Comp.BatteryNominal_kWh(j));
    Case=repmat(cases(j),nn,1);
    Flights{j}=table(Case,t,phase,x,h,V,gam*180/pi,thrust,drag,lift,power,accel,E,SOC,...
        'VariableNames',{'Case','Time_s','Phase','Distance_m','Altitude_m','Speed_m_s',...
        'FlightPathAngle_deg','Thrust_N','Drag_N','Lift_N','Power_kW','Acceleration_m_s2',...
        'Energy_kWh','CruisePackSOC_pct'});
    at=interp1(ta,za,transition,'pchip');
    Etotal=E(end); pack=Etotal/p.usable; mbat=1000*pack/p.packWhkg;
    stabilized=abs(at(2)-p.hTarget)<2 && abs(at(3)-p.Vc)<0.2 && abs(at(4))*180/pi<0.2;
    Row=table(cases(j),Pmax,ye(end,1),te(end),at(2),at(3),stabilized,...
        E(ng),at(5)-E(ng),Etotal-at(5),Etotal,pack,mbat,p.m-mbat,SOC(end),x(end)/1000,...
        'VariableNames',{'Case','MaxPower_kW','GroundRoll_m','LiftOffTime_s',...
        'AltitudeAtCruiseStart_m','SpeedAtCruiseStart_m_s','CruiseStabilized',...
        'GroundEnergy_kWh','TransitionEnergy_kWh','CruiseWindowEnergy_kWh','MissionEnergy_kWh',...
        'MissionBatteryNominal_kWh','MissionBatteryMass_kg','RemainingMass_kg',...
        'CruisePackFinalSOC_pct','Distance_km'});
    Summary=[Summary;Row];
end
History=vertcat(Flights{:});
writetable(History,'Aircraft_Flight_Dynamics_Results.csv');
writetable(Summary,'Aircraft_Mission_Summary.csv');
save('Aircraft_Flight_Animation_Data.mat','Flights','Summary','p','cases','transition','cruiseTime');
fprintf('Stall speed %.2f m/s; lift-off target %.2f m/s\n',p.Vs,p.Vlo);
disp('Mission summary (unconstrained energy demand, fixed gross mass):'); disp(Summary);
if any(~Summary.CruiseStabilized), warning('One or more cases did not stabilize before cruise window.'); end
if any(Summary.CruisePackFinalSOC_pct<20), fprintf('M16 cruise-only battery does not cover full mission with 20%% reserve.\n'); end

%% 4. Flight dynamics figures
figure('Name','M18 - Flight Dynamics'); tiledlayout(2,3);
vars={'Altitude_m','Speed_m_s','FlightPathAngle_deg','Thrust_N','Power_kW','Energy_kWh'};
ylabels={'Altitude [m]','Speed [m/s]','Flight path angle [deg]','Thrust [N]','Electrical power [kW]','Energy [kWh]'};
for k=1:numel(vars)
    nexttile; hold on;
    for j=1:3
        F=Flights{j}; plot(F.Time_s,F.(vars{k}),'LineWidth',1.6);
    end
    xlabel('Time [s]'); ylabel(ylabels{k}); grid on;
    if k<=5, xlim([0 180]); end
    if k==1, yline(p.hTarget,'--','HandleVisibility','off'); end
    if k==2, yline(p.Vc,'--','HandleVisibility','off'); end
    if k==1, legend(cases,'Location','best'); end
end
sgtitle('M18 - Point-mass flight dynamics (idealized)');
figure('Name','M18 - Trajectory and Energy'); tiledlayout(2,2);
nexttile; hold on;
for j=1:3
    F=Flights{j}; plot(F.Distance_m/1000,F.Altitude_m,'LineWidth',1.6);
end
xlabel('Distance [km]'); ylabel('Altitude [m]'); xlim([0 6]); grid on; legend(cases,'Location','best'); title('Early flight path');
nexttile; hold on;
for j=1:3
    F=Flights{j}; plot(F.Time_s/60,F.CruisePackSOC_pct,'LineWidth',1.6);
end
yline(20,'--','Reserve threshold','HandleVisibility','off'); xlabel('Time [min]'); ylabel('Nominal SOC [%]'); grid on; title('M16 cruise-only battery');
nexttile; bar(categorical(cases,cases),Summary.MissionEnergy_kWh); ylabel('Energy [kWh]'); grid on; title('Full modeled mission energy');
nexttile; bar(categorical(cases,cases),Summary.MissionBatteryMass_kg); yline(p.m,'--','Gross mass'); ylabel('Mass [kg]'); grid on; title('Required nominal pack mass');

%% Local functions
function [dy,F,D,L,P,acc] = groundRhs(~,y,j,Pmax,p)
    V=max(y(2),0); q=0.5*p.rho*V^2;
    L=q*p.S*p.CLroll; D=q*p.S*(p.CD0+p.K*p.CLroll^2);
    F=thrustAt(Pmax,V,j,p); P=Pmax;
    acc=(F-D-p.mu*max(p.W-L,0))/p.m;
    dy=[V;acc;P/3600];
end
function [value,isterminal,direction]=liftEvent(~,y,p)
    value=y(2)-p.Vlo; isterminal=1; direction=1;
end
function [dz,F,D,L,P,acc] = airRhs(~,z,j,Pmax,p)
    h=z(2); V=max(z(3),1); gam=z(4); q=0.5*p.rho*V^2;
    % Simple altitude-to-flight-path-angle and speed feedback laws.
    gamCmd=min(p.gammaMax,max(-p.gammaMax,(p.hTarget-h)/max(15*V,1)));
    gamRateCmd=(gamCmd-gam)/p.tauGamma;
    CL=min(p.CLmax,max(0,(p.W*cos(gam)+p.m*V*gamRateCmd)/(q*p.S)));
    L=q*p.S*CL; D=q*p.S*(p.CD0+p.K*CL^2);
    Fcmd=max(0,D+p.W*sin(gam)+p.m*(p.Vc-V)/p.tauV);
    if j<=2
        beta=p.TPR(j)*max(1-V/p.ve(j),1e-6);
        P=min(Pmax,Fcmd/beta);
    else
        u=2*(Fcmd/p.B)/(sqrt(V^2+4*Fcmd/p.B)+V);
        P=min(Pmax,Fcmd*(V+u)/(1000*p.eta));
    end
    F=thrustAt(P,V,j,p);
    acc=(F-D-p.W*sin(gam))/p.m;
    dz=[V*cos(gam);V*sin(gam);acc;(L-p.W*cos(gam))/(p.m*V);P/3600];
end
function F=thrustAt(P,V,j,p)
    if j<=2
        F=P*p.TPR(j)*max(1-V/p.ve(j),0);
    else
        ideal=p.eta*P*1000; lo=0; hi=(ideal/p.B)^(1/3);
        for k=1:40
            u=(lo+hi)/2;
            if p.B*u*(V+u)^2<ideal, lo=u; else, hi=u; end
        end
        u=(lo+hi)/2; F=p.B*u*(V+u);
    end
end
