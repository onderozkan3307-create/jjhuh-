%% M29 - Create a NEW reference for the existing M15/M16/M18 workflow.
% Use confirmed (not merely interpolated) equal-power CFD runs when available.
clear; clc;
assert(isfile('M28_equal_power_confirmed_results.csv'), ...
    'Run actual equal-power CFD confirmation and rerun M28 first.');
T=readtable('M28_equal_power_confirmed_results.csv','TextType','string');
S=T(ismember(T.Case,["OFF","RF"]),:);
assert(height(S)==2 && numel(unique(S.Case))==2,'Need OFF and RF.');
Ptarget=375.8678;
assert(all(abs(S.Ptotal_W/Ptarget-1)<=.01),'Unexpected reference power.');
assert(all(S.EffectiveVelocity_m_s>45),'Cruise speed exceeds jet speed.');
% M15/M18 use pressure-matched lumped jet. Do not fit large pressure thrust.
assert(all(abs(S.Pressure_N)<=.05*S.Momentum_N),'Pressure term too large.');
Case=repmat("Plasma OFF",height(S),1); Case(S.Case=="RF")="Plasma ON";
% Rescale within the 1% confirmed power tolerance to the M15 reference.
Thrust_N=S.Momentum_N.*Ptarget./S.Ptotal_W; Velocity_m_s=S.EffectiveVelocity_m_s;
MassFlow_g_s=1000*S.mdot_out_kg_s.*Ptarget./S.Ptotal_W;
ThrustToPower_N_kW=1000*Thrust_N/Ptarget;
Ref=table(Case,Thrust_N,Velocity_m_s,MassFlow_g_s,ThrustToPower_N_kW);
writetable(Ref,'Fixed_Geometry_Comparison_CFD_NEW.csv');
disp(Ref);
fprintf('Copy only to a separate mission folder; inspect M15 required columns.\n');
fprintf('Run copied M15, M16, M18, M19/M20; compare with archived original.\n');
