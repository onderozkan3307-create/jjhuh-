function T=cfdMetrics(file)
% Only converged rows with complete full-revolution SI reports.
T=readtable(file,'TextType','string');
T=T(T.Converged==1,:);
assert(~isempty(T),'No completed CFD rows.');
vars={'Dexit_mm','PR','Psrc_W','Qgas_W','Volume_m3','Area_m2',...
    'mdot_in_kg_s','mdot_out_kg_s','Momentum_N','Pressure_N',...
    'JetPower_W','Hin_W','Hout_W','Tout_K','Uout_m_s','MachMax','Cells'};
X=T{:,vars};
assert(all(isfinite(X(:))),'Missing or nonfinite CFD values.');
cp=1005; g=1.4; Tin=300; etaC=.75; etaM=.9;
V=pi*.005^2*.03;
A=pi*(T.Dexit_mm/2000).^2;
assert(all(T.PR>1 & T.mdot_in_kg_s>0 & T.mdot_out_kg_s>0 & ...
    T.Momentum_N>0 & T.JetPower_W>=0 & T.Psrc_W>=0 & ...
    T.Qgas_W>=0 & T.Qgas_W<=T.Psrc_W & T.Cells>0),'Invalid CFD input.');
assert(all(abs(T.Volume_m3/V-1)<.02 & abs(T.Area_m2./A-1)<.02),...
    'Check full 2*pi volume/area and geometric units.');
T.MassError_pct=100*abs(T.mdot_out_kg_s-T.mdot_in_kg_s)./T.mdot_in_kg_s;
T.T0in_K=Tin*(1+(T.PR.^((g-1)/g)-1)/etaC);
T.Pcomp_W=T.mdot_in_kg_s.*cp.*(T.T0in_K-Tin)/etaM;
T.Ptotal_W=T.Pcomp_W+T.Psrc_W;
% Both total enthalpy flows must be positive in streamwise direction
% and use a consistent sensible reference; NO duplicate kinetic energy.
T.HeatResidual_W=T.Hout_W-T.Hin_W-T.Qgas_W;
T.HeatError_pct=100*abs(T.HeatResidual_W)./max(T.Ptotal_W,1);
T.GrossThrust_N=T.Momentum_N+T.Pressure_N;
T.JetEta_pct=100*T.JetPower_W./T.Ptotal_W;
T.TPR_N_kW=1000*T.GrossThrust_N./T.Ptotal_W;
T.EffectiveVelocity_m_s=T.Momentum_N./T.mdot_out_kg_s;
T.Valid=T.MassError_pct<=.5 & T.HeatError_pct<=2 & ...
    T.JetEta_pct<=100 & T.GrossThrust_N>0 & ...
    T.JetPower_W+1e-6>=T.Momentum_N.^2./(2*T.mdot_out_kg_s);
end
