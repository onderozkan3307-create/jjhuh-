%% M26 - Measured numerical EM result -> bulk gas source (no fabricated data)
clear; clc;
Psrc=127.8; etaSrc=.70; etaFeed=.95; etaGas=.90;
V=pi*(.005)^2*.03;
H=readtable('HFSS_2450MHz.csv','TextType','string');
need={'Case','f_GHz','Pinc_W','S11_dB','S21_dB','Pabs_plasma_W','Pother_W','Converged'};
assert(all(ismember(need,H.Properties.VariableNames)),'Check CSV headers.');
H=H(H.Converged==1 & abs(H.f_GHz-2.45)<1e-6,:);
assert(~isempty(H)&&sum(H.Case=="REF")==1,'Need one converged REF row.');
% -Inf dB is permitted for zero transmitted/reflected power.
assert(all(isfinite(H.Pinc_W)&H.Pinc_W>0 & ~isnan(H.S11_dB) & ...
    ~isnan(H.S21_dB) & H.S11_dB<=0 & H.S21_dB<=0 & ...
    isfinite(H.Pabs_plasma_W)&H.Pabs_plasma_W>=0 & ...
    isfinite(H.Pother_W)&H.Pother_W>=0),'Invalid EM data.');
R=10.^(H.S11_dB/10); X=10.^(H.S21_dB/10);
A=H.Pabs_plasma_W./H.Pinc_W;
B=H.Pother_W./H.Pinc_W;
res=1-R-X-A-B;
assert(all(abs(res)<=.02 & A<=1 & R+X<=1.02),'EM energy closure >2%%.');
Q=etaGas*etaSrc*etaFeed*Psrc*A;
out=table(H.Case,R,X,A,B,res,Q,Q/V,...
    'VariableNames',{'Case','ReflectedFraction','TransmittedFraction',...
    'PlasmaAbsorbedFraction','OtherLossFraction','ClosureResidual',...
    'Qgas_W','Source_W_m3'});
disp(out); writetable(out,'HFSS_to_CFD.csv');
fprintf('REF Qgas = %.6g W; source = %.6g W/m^3\n',...
    out.Qgas_W(out.Case=="REF"),out.Source_W_m3(out.Case=="REF"));
