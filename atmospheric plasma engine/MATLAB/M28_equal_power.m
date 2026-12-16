%% M28 - Equal electrical power, same nozzle geometry; interpolated screening
clear; clc; close all;
Ptarget=375.8678; D=7.989;
T=cfdMetrics('Equal_power_sweep.csv');
T=T(T.Valid&T.Mesh=="medium"&abs(T.Dexit_mm-D)<.001,:);
cases=["OFF";"RF";"HEATER"]; rows=table();
for j=1:numel(cases)
    S=T(T.Case==cases(j),:); S=sortrows(S,'Ptotal_W');
    if isempty(S)&&cases(j)=="HEATER"
        warning('Heater comparison omitted: no valid rows.'); continue
    end
    assert(height(S)>=2 && all(diff(S.Ptotal_W)>0),'Need distinct power points.');
    assert(Ptarget>=min(S.Ptotal_W)&&Ptarget<=max(S.Ptotal_W),...
        'Target not bracketed: run extra CFD pressure cases, no extrapolation.');
    fields={'PR','Psrc_W','Qgas_W','mdot_out_kg_s','Momentum_N',...
        'Pressure_N','JetPower_W','GrossThrust_N','EffectiveVelocity_m_s'};
    vals=interp1(S.Ptotal_W,S{:,fields},Ptarget,'linear');
    A=array2table(vals,'VariableNames',fields);
    A.Case=cases(j); A.Ptotal_W=Ptarget;
    A.JetEta_pct=100*A.JetPower_W/Ptarget;
    A.TPR_N_kW=1000*A.GrossThrust_N/Ptarget;
    rows=[rows;A];
end
disp(rows); writetable(rows,'M28_equal_power_results.csv');
figure('Color','w'); tiledlayout(1,2);
nexttile; bar(categorical(rows.Case),rows.GrossThrust_N); ylabel('Gross jet [N]'); grid on;
nexttile; bar(categorical(rows.Case),rows.TPR_N_kW); ylabel('Gross N/kW'); grid on;
sgtitle('Equal electrical power: interpolated CFD screening');
exportgraphics(gcf,'M28_equal_power.png','Resolution',200);

%% Optional real solver confirmation (preferred final output)
if isfile('Equal_power_confirmed.csv')
    C=cfdMetrics('Equal_power_confirmed.csv');
    C=C(C.Valid & abs(C.Dexit_mm-D)<.001 & ...
        abs(C.Ptotal_W/Ptarget-1)<=.01,:);
    assert(sum(C.Case=="OFF")==1 && sum(C.Case=="RF")==1,...
        'Need exactly one valid actual OFF and RF at +/-1% target power.');
    assert(numel(unique(C.Case))==height(C),'Duplicate confirmed cases.');
    writetable(C,'M28_equal_power_confirmed_results.csv');
    disp(C(:,{'Case','Ptotal_W','GrossThrust_N','TPR_N_kW','JetEta_pct'}));
end
