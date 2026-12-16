%% M23 - Energy conservation audit of atmospheric microwave jet claims
% Independent reference-point analysis inspired by Wright et al. (2020).
% Ye et al., AIP Advances 10, 055002, doi:10.1063/5.0005814
% Wright et al., AIP Advances 10, 099101, doi:10.1063/5.0013575
% Ye et al. reply, AIP Advances 10, 099102, doi:10.1063/5.0016674
% Assumptions: stationary engine, ambient inlet/pressure-matched exit,
% only the supplied air mass flow, no entrainment or other energy source.
% F_ball is a blocked-exit pressure force, NOT a measured free-jet thrust.
clearvars; clc; close all;

%% Reference point from Ye et al. reply
rho = 1.23;                 % kg/m^3, stated reference density
Q = 0.5e-3;                 % m^3/s, explicit 0.5 L/s reference point
mdot = rho*Q;               % kg/s
D = 0.024;                  % m, tube inner diameter
A = pi*D^2/4;
dp_ball = 24e3;             % Pa, reported pressure estimate
Pmw = 400;                  % W, microwave power (not wall-plug power)
Pcomp = 100;                % W, illustrative compressor estimate from reply
F_ball = dp_ball*A;
v_hyp = F_ball/mdot;        % m/s, algebraic implication only
P_hyp = F_ball^2/(2*mdot);  % W, minimum kinetic power for this hypothesis

%% Power budgets (generous upper bounds, not predictions)
Case = ["Microwave only"; "Microwave + estimated compressor"];
AvailablePower_W = [Pmw; Pmw+Pcomp];
MassFlow_g_s = repmat(mdot*1000,2,1);
PressureForce_N = repmat(F_ball,2,1);
IdealFreeJetBound_N = sqrt(2*mdot*AvailablePower_W);
ApparentEfficiency_pct = 100*P_hyp./AvailablePower_W;
ForceToBoundRatio = F_ball./IdealFreeJetBound_N;
RequiredJetPower_kW = repmat(P_hyp/1000,2,1);
HypotheticalVelocity_m_s = repmat(v_hyp,2,1);
RequiredMassFlow_g_s = 1000*F_ball^2./(2*AvailablePower_W);
Summary = table(Case,AvailablePower_W,MassFlow_g_s,PressureForce_N,...
    IdealFreeJetBound_N,ApparentEfficiency_pct,ForceToBoundRatio,...
    RequiredJetPower_kW,HypotheticalVelocity_m_s,RequiredMassFlow_g_s);
fprintf('M23 | Wuhan reference-point energy audit\n');
disp(Summary);
fprintf('Pressure force is not free-jet thrust. Apparent efficiency is hypothetical.\n');
fprintf('400 W microwave power is not necessarily 400 W electrical input.\n');
fprintf('500 W budget grants all 100 W compressor power as useful energy.\n\n');

%% Independent cross-check of a reference point in Wright et al.
% Their text gives approx. 0.7 N for 600 W, 1.15 m^3/h at standard conditions.
Q_wright = 1.15/3600;
mdot_wright = rho*Q_wright;
F_wright = sqrt(2*mdot_wright*600);
fprintf('Wright reference check (600 W, 1.15 m^3/h): %.4f N (paper: ~0.7 N).\n',F_wright);

%% Parametric energy bounds (not a fitted engine model)
P = (0:5:1000)';
eta = [0.1 0.6 1];         % hypothetical fraction of input reaching jet KE
F10 = sqrt(2*mdot*P*eta(1));
F60 = sqrt(2*mdot*P*eta(2));
F100 = sqrt(2*mdot*P*eta(3));
Sweep = table(P,F10,F60,F100,'VariableNames', ...
    {'AvailablePower_W','Bound10pct_N','Bound60pct_N','Bound100pct_N'});

%% Figures (explicit light theme for readable report exports)
f = figure('Name','M23 - Energy conservation audit','Color','w', ...
    'Position',[100 100 1200 760]);
if isprop(f,'Theme'), f.Theme = 'light'; end
layout = tiledlayout(f,2,2,'TileSpacing','compact','Padding','compact');
ax = nexttile(layout);
plot(ax,P,F10,'--','LineWidth',1.7); hold(ax,'on');
plot(ax,P,F60,'-.','LineWidth',1.7);
plot(ax,P,F100,'LineWidth',2);
scatter(ax,400,IdealFreeJetBound_N(1),45,'k','filled','HandleVisibility','off');
scatter(ax,500,IdealFreeJetBound_N(2),45,'k','filled','HandleVisibility','off');
xlabel(ax,'Available power [W]'); ylabel(ax,'Free-jet thrust bound [N]');
title(ax,'Energy-limited free jet'); legend(ax,'10%','60%','100%','Location','northwest');

ax = nexttile(layout);
bar(ax,categorical({'400 W limit','500 W limit','Ball force'}, ...
    {'400 W limit','500 W limit','Ball force'}),[IdealFreeJetBound_N;F_ball]);
ylabel(ax,'Force [N]'); title(ax,'Different physical force quantities');

ax = nexttile(layout);
Ftest = linspace(0,F_ball,300);
plot(ax,Ftest,Ftest.^2/(2*mdot)/1000,'LineWidth',2); hold(ax,'on');
yline(ax,0.4,'--','400 W'); yline(ax,0.5,':','500 W');
scatter(ax,F_ball,P_hyp/1000,45,'filled');
xlabel(ax,'Hypothetical free-jet thrust [N]'); ylabel(ax,'Minimum jet power [kW]');
title(ax,'Power implied by a thrust hypothesis');

ax = nexttile(layout);
bar(ax,categorical({'400 W','500 W'},{'400 W','500 W'}),ApparentEfficiency_pct);
set(ax,'YScale','log'); hold(ax,'on'); yline(ax,100,'--','100% ceiling');
ylim(ax,[50 1e5]); ylabel(ax,'Apparent efficiency [%]');
title(ax,'If ball force were interpreted as thrust');

axs = findall(f,'Type','axes');
for k=1:numel(axs)
    set(axs(k),'Color','w','XColor','k','YColor','k','FontSize',11, ...
        'GridColor',[0.5 0.5 0.5]);
    axs(k).Title.Color = 'k';
    grid(axs(k),'on'); box(axs(k),'on');
end
sgtitle(f,'M23 | Pressure-force interpretation vs energy conservation','Color','k');

%% Save outputs
writetable(Summary,'M23_Energy_Conservation_Summary.csv');
writetable(Sweep,'M23_Energy_Bounds_Sweep.csv');
exportgraphics(f,'M23_Energy_Conservation.png','Resolution',200,'BackgroundColor','white');
% This is a fixed-reference audit, not a digitization of the full published data.
