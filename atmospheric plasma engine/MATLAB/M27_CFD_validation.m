%% M27 - CFD data checks; no assumed CFD result
clear; clc; close all;
T=cfdMetrics('CFD_results.csv');
disp(T(:,{'Case','Mesh','MassError_pct','HeatError_pct','GrossThrust_N',...
    'Ptotal_W','JetEta_pct','TPR_N_kW','Valid'}));
writetable(T,'CFD_validated_metrics.csv');
% Compare identical case, source and PR on medium/fine.
C=unique(T.Case,'stable');
for i=1:numel(C)
    M=T(T.Case==C(i)&T.Mesh=="medium"&T.Valid,:);
    F=T(T.Case==C(i)&T.Mesh=="fine"&T.Valid,:);
    if height(M)==1 && height(F)==1
        assert(abs(M.PR-F.PR)<1e-8 && abs(M.Qgas_W-F.Qgas_W)<1e-5 && ...
            abs(M.Dexit_mm-F.Dexit_mm)<1e-8,'Nonidentical mesh cases.');
        x=[M.mdot_out_kg_s M.Tout_K M.GrossThrust_N];
        y=[F.mdot_out_kg_s F.Tout_K F.GrossThrust_N];
        err=100*abs(x-y)./max(abs(y),1e-9);
        fprintf('%s medium/fine: mdot %.3f%%, T %.3f%%, F %.3f%%; pass=%d\n',...
            C(i),err,all(err<2));
    end
end
V=T(T.Valid&T.Mesh=="medium",:);
if ~isempty(V)
    figure('Color','w'); tiledlayout(2,2);
    items={'GrossThrust_N','Ptotal_W','JetEta_pct','TPR_N_kW'};
    yl={'Gross jet [N]','Electrical input [W]','Jet KE [%]','Gross thrust/power [N/kW]'};
    for j=1:4
        nexttile; bar(categorical(V.Case),V.(items{j})); ylabel(yl{j}); grid on;
    end
    sgtitle('Fixed supply comparison: not equal electrical power');
    exportgraphics(gcf,'M27_CFD_comparison.png','Resolution',200);
end
