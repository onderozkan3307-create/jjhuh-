%% M30 - S14 vs S15 HFSS comparison
clear; clc; close all;

A = load('S14_reference_results.mat');
B = load('S15_HFSS_results.mat');

S14 = A.out;
S15 = B.out;

names = {'T_opt','Te_opt','p_opt','mdot_opt', ...
    'v_opt','F_opt','P_opt'};

titles = {'Chamber Temperature','Exit Temperature', ...
    'Chamber Pressure','Mass Flow Rate', ...
    'Exit Velocity','Estimated Thrust', ...
    'Plasma Electrical Power'};

units = {'K','K','kPa','g/s','m/s','N','W'};

Final14 = zeros(7,1);
Final15 = zeros(7,1);

figure('Color','w','Position',[100 100 1400 850]);
tiledlayout(3,3,'TileSpacing','compact');

for k = 1:numel(names)

    [t14,y14] = signalData(S14,names{k});
    [t15,y15] = signalData(S15,names{k});

    nexttile;
    plot(t14,y14,'b','LineWidth',1.8);
    hold on;
    plot(t15,y15,'r','LineWidth',1.8);
    grid on;

    title(titles{k});
    xlabel('Time [s]');
    ylabel(units{k});

    legend('S14 - Assumed','S15 - HFSS', ...
        'Location','best');

    Final14(k) = y14(end);
    Final15(k) = y15(end);

end

% Thermal power comparison
nexttile;

bar([Final14(7)*0.7*0.95*0.9*0.8*0.9, ...
    Final15(7)*0.7*0.95*0.098201983344*0.9]);

xticklabels({'S14','S15'});
ylabel('Thermal Power [W]');
title('Gas Heating Power');
grid on;

sgtitle('S14 Assumed vs S15 HFSS Integrated Model');

Difference_pct = 100*(Final15-Final14)./Final14;

Results = table(titles',units',Final14,Final15, ...
    Difference_pct,'VariableNames', ...
    {'Parameter','Unit','S14','S15','Change_pct'});

disp(Results);

writetable(Results,'M30_S14_S15_Comparison.csv');

exportgraphics(gcf,'M30_S14_S15_Comparison.png', ...
    'Resolution',300);

function [t,y] = signalData(out,name)

s = out.get(name);

if isa(s,'timeseries')
    t = s.Time;
    y = squeeze(s.Data);

elseif isstruct(s) && isfield(s,'time')
    t = s.time;
    y = squeeze(s.signals.values);

elseif isnumeric(s)
    t = out.get('tout');
    y = squeeze(s);

    assert(numel(t)==numel(y), ...
        'Signal time length mismatch.');

else
    error('Unsupported signal format: %s',name);
end

t = t(:);
y = y(:);
end