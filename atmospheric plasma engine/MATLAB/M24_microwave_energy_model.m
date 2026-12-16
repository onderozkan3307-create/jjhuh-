%% M24 - Microwave energy budget (parametric, not EM/plasma simulation)
% Efficiencies and S11 are illustrative assumptions, not Wuhan measurements.
% Power at the chamber input reference plane is distinct from electrical input.
clearvars; clc; close all;

f_Hz = 2.45e9;             % Reference frequency (metadata only)
etaSource = 0.70;          % electrical-to-microwave source efficiency
etaFeed = 0.95;            % forward transmission efficiency
S11_dB = -10;              % assumed chamber input reflection, dB
etaPlasma = 0.80;          % fraction of accepted RF dissipated in plasma
etaGas = 0.90;             % fraction of plasma deposition heating bulk gas
cp = 1005;                 % J/(kg K), constant-property approximation
mdot = 0.615e-3;           % kg/s, Wuhan reference mass flow
T0 = 300;                  % reference inlet total temperature [K]
Pcomp = 100;               % W, illustrative compressor electrical input
assert(all([etaSource etaFeed etaPlasma etaGas]>0 & ...
    [etaSource etaFeed etaPlasma etaGas]<=1) && S11_dB<=0);

% Three reference cases: same electrical vs same incident RF is NOT the same.
caseName = ["400 W electrical"; "400 W incident RF"; "S12 source input"];
Pel = [400; 400/(etaSource*etaFeed); 127.8];
B = budget(Pel,etaSource,etaFeed,S11_dB,etaPlasma,etaGas);
% The S12 case has a different flow; no Wuhan flow assumption there.
flow = [mdot; mdot; 12.425e-3];
Tin = [T0; T0; 318.301];
dT0 = B.Qgas./(flow*cp);
etaNet = 100*B.Qgas./Pel;
PcompCase = [Pcomp; Pcomp; 253.9204];
Ptotal = Pel + PcompCase;
Reference = table(caseName, Pel,B.Prf,B.Pinc,B.Pref,B.Paccepted, ...
    B.Pplasma,B.Qgas,B.Lsource,B.Lfeed,B.Lother,B.Lnongas, ...
    etaNet,flow*1000,dT0,Tin+dT0,PcompCase,Ptotal,B.residual, ...
    'VariableNames',{'Case','SourceElectrical_W','GeneratedRF_W', ...
    'IncidentRF_W','ReflectedRF_W','AcceptedRF_W','PlasmaDeposition_W', ...
    'GasHeating_W','SourceLoss_W','FeedLoss_W','OtherAcceptedLoss_W', ...
    'NonGasPlasmaLoss_W','NetHeatEfficiency_pct','MassFlow_g_s', ...
    'TotalTemperatureRise_K','EstimatedOutletTotalTemperature_K', ...
    'CompressorElectrical_W','TotalElectrical_W','BalanceResidual_W'});
disp('M24 reference cases (assumed efficiencies, no measured S11):');
disp(Reference);
fprintf('Reference frequency: %.2f GHz (no frequency response solved)\n',f_Hz/1e9);
fprintf('S12 prior heat input: %.3f W; revised illustrative heat: %.3f W\n', ...
    0.60*127.8,B.Qgas(3));
assert(max(abs(B.residual))<1e-8,'Energy balance failed');
writetable(Reference,'M24_Microwave_Reference_Results.csv');

% Sensitivity to power and reflection; the efficiencies remain independent inputs.
P = (0:10:600)';
s11List = [-3 -6 -10 -15 -20];
[PG,SG] = ndgrid(P,s11List);
G = budget(PG,etaSource,etaFeed,SG,etaPlasma,etaGas);
Sweep = table(PG(:),SG(:),G.Pinc(:),G.Pref(:),G.Paccepted(:), ...
    G.Pplasma(:),G.Qgas(:),G.Qgas(:)/(mdot*cp), ...
    100*etaSource*etaFeed*(1-10.^(SG(:)/10))*etaPlasma*etaGas, ...
    G.residual(:),'VariableNames',{'SourceElectrical_W','S11_dB', ...
    'IncidentRF_W','ReflectedRF_W','AcceptedRF_W','PlasmaDeposition_W', ...
    'GasHeating_W','TotalTemperatureRise_K','NetHeatEfficiency_pct','BalanceResidual_W'});
assert(max(abs(G.residual(:)))<1e-8,'Sweep energy balance failed');
writetable(Sweep,'M24_Microwave_Sensitivity.csv');
save('M24_Microwave_Parameters.mat','f_Hz','etaSource','etaFeed', ...
    'S11_dB','etaPlasma','etaGas','cp','mdot','T0','Pcomp');

fig=figure('Name','M24 - Microwave energy model','Color','w', ...
    'Position',[100 80 1250 790]);
tiledlayout(2,2,'Padding','compact','TileSpacing','compact');
nexttile;
bar([B.Qgas(1),B.Lsource(1),B.Lfeed(1),B.Pref(1),B.Lother(1),B.Lnongas(1)]);
xticklabels({'Gas heat','Source loss','Feed loss','Reflected','Other RF','Non-gas'});
xtickangle(20); ylabel('Power [W]'); title('400 W electrical input: energy balance'); grid on;
nexttile;
plot(P,G.Qgas,'LineWidth',1.7); grid on; xlabel('Source electrical input [W]');
ylabel('Bulk gas heat [W]'); title('Sensitivity to assumed reflection');
legend(compose('S11 = %g dB',s11List),'Location','northwest');
nexttile;
s = linspace(-30,0,301);
refl = 10.^(s/10);
plot(s,100*refl,'LineWidth',1.8); hold on;
plot(s,100*etaSource*etaFeed*(1-refl)*etaPlasma*etaGas,'LineWidth',1.8);
xline(S11_dB,':','Assumed reference'); grid on; ylim([0 100]);
xlabel('S11 [dB]'); ylabel('Fraction [%]'); title('Reflection vs net heating efficiency');
legend('Reflected / incident','Gas heat / electrical input','Location','best');
nexttile;
bar([B.Qgas(1),B.Qgas(2); 0.60*Pel(1),0.60*Pel(2)]');
xticklabels({'400 W electrical','400 W incident RF'}); ylabel('Gas heat [W]');
title('Detailed budget vs previous 60% assumption'); grid on;
legend('M24 assumed budget','Previous lumped 60%','Location','northwest');
sgtitle('M24 | Illustrative microwave power budget (not HFSS or plasma validation)');
set(findall(fig,'Type','axes'),'Color','w','XColor','k','YColor','k');
set(findall(fig,'Type','text'),'Color','k');
set(findall(fig,'Type','legend'),'Color','w','TextColor','k','EdgeColor','k');
exportgraphics(fig,'M24_Microwave_Energy_Model.png','Resolution',200,'BackgroundColor','white');

function B=budget(Pel,etaSource,etaFeed,S11_dB,etaPlasma,etaGas)
    B.Prf = Pel.*etaSource;
    B.Pinc = B.Prf.*etaFeed;
    B.Pref = B.Pinc.*10.^(S11_dB./10);
    B.Paccepted = B.Pinc-B.Pref;
    B.Pplasma = B.Paccepted.*etaPlasma;
    B.Qgas = B.Pplasma.*etaGas;
    B.Lsource = Pel-B.Prf;
    B.Lfeed = B.Prf-B.Pinc;
    B.Lother = B.Paccepted-B.Pplasma;
    B.Lnongas = B.Pplasma-B.Qgas;
    B.residual = Pel-(B.Qgas+B.Lsource+B.Lfeed+B.Pref+B.Lother+B.Lnongas);
end
