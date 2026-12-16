%% M31 - Equal-power atmospheric engine comparison
% Run after M28. Place this script alongside M28_equal_power_confirmed_results.csv.
% Particle motion is ONLY a schematic visualization of steady CFD results;
% it is not a CFD particle-tracking solution or a transient plasma simulation.
clear; clc; close all;

folder = fileparts(mfilename('fullpath'));
if isempty(folder), folder = pwd; end
csvFile = fullfile(folder,'M28_equal_power_confirmed_results.csv');
assert(isfile(csvFile), ...
    'Place M28_equal_power_confirmed_results.csv in the same folder as M31.');

T = readtable(csvFile,'TextType','string');
order = ["OFF"; "RF"; "HEATER"];
needed = {'Case','Valid','PR','Dexit_mm','Ptotal_W','Pcomp_W','Psrc_W', ...
    'Qgas_W','GrossThrust_N','EffectiveVelocity_m_s','mdot_out_kg_s', ...
    'Tout_K','JetEta_pct','TPR_N_kW'};
assert(all(ismember(needed,T.Properties.VariableNames)), ...
    'Input must be the confirmed M28 metrics CSV, not the raw Fluent CSV.');
T.Case = upper(strtrim(string(T.Case)));
ix = zeros(3,1);
for k = 1:3
    ixk = find(T.Case == order(k));
    assert(numel(ixk)==1,'Need exactly one %s row.',char(order(k)));
    ix(k) = ixk;
end
T = T(ix,:);
assert(all(ismember(lower(string(T.Valid)),["1","true"])), ...
    'One or more M28 cases failed verification.');
assert(all(abs(T.Dexit_mm-7.989)<0.001), 'Nozzle geometry must be identical.');
assert(all(abs(T.Ptotal_W/375.8678-1)<=0.01), ...
    'Total power must lie within 1 percent of the M28 target.');
V = T.EffectiveVelocity_m_s;
assert(all(isfinite(V) & V>0), 'Invalid effective exit velocity.');
assert(all(abs(T.Ptotal_W-T.Pcomp_W-T.Psrc_W)<0.05), ...
    'Electrical power terms do not balance.');
assert(all(T.Qgas_W>=0 & T.Qgas_W<=T.Psrc_W+1e-8), ...
    'Invalid gas heating power.');
disp(T(:,{'Case','Ptotal_W','GrossThrust_N','TPR_N_kW','JetEta_pct'}));

% Geometry from CFD_profile_points_mm.csv:
% chamber radius 5 mm, constant from x=0 to 40 mm;
% nozzle contracts from x=40 to 50 mm to radius 3.9945 mm.
xWall = [0 10 40 50];
rWall = [5 5 5 7.989/2];
names = {'PLASMA OFF','RF PLASMA','RESISTIVE HEATER'};
col = [0.24 0.67 0.96; 1.00 0.47 0.23; 0.95 0.78 0.24];
bg = [0.055 0.075 0.11];
panel = [0.09 0.12 0.17];
fg = [0.90 0.94 0.98];
muted = [0.67 0.74 0.82];

fig = figure('Name','M31 - Final engine comparison (layout v2)', ...
    'Color',bg,'NumberTitle','off','Units','pixels', ...
    'Position',[35 55 1440 810],'Resize','off', ...
    'MenuBar','none','ToolBar','none');
% Fixed figure-normalized regions. Labels are independent of axes,
% so an aspect-ratio constraint cannot move them into the main heading.
left = [0.067 0.390 0.713];
width = 0.252;
engineY = 0.580;
engineH = 0.147;
chartY = 0.105;
chartH = 0.310;

putText(fig,[0.03 0.931 0.94 0.047], ...
    'ATMOSPHERIC PROPULSION | EQUAL ELECTRICAL POWER',fg,19,'bold');
putText(fig,[0.03 0.886 0.94 0.033], ...
    'Confirmed Fluent results | HFSS-informed gas heating | Schematic flow replay',muted,11,'normal');
annotation(fig,'line',[0.04 0.96],[0.875 0.875], ...
    'Color',[0.25 0.32 0.40],'LineWidth',0.8);

N = 90;
rng(31);
phase = rand(N,1);
radial = 2*rand(N,1)-1;
radial = 0.84*radial;
particle = gobjects(3,1);

% Dark panels with explicit colors (independent of MATLAB theme).
for k = 1:3
    ax = axes('Parent',fig,'Units','normalized', ...
        'Position',[left(k) engineY width engineH], ...
        'PositionConstraint','innerposition');
    hold(ax,'on');
    set(ax,'Color',panel,'XColor',muted,'YColor',muted, ...
        'FontSize',10,'Box','on','Layer','top');
    xlim(ax,[-2 52]); ylim(ax,[-8 8]);
    pbaspect(ax,[54 16 1]);
    xticks(ax,[0 10 20 30 40 50]); yticks(ax,[-5 0 5]);
    xlabel(ax,'Axial position [mm]','Color',muted);
    ylabel(ax,'Radius [mm]','Color',muted);
    % Region x=10..40 mm; shaded only to indicate the heat-source region,
    % not a CFD temperature contour or plasma-density distribution.
    patch(ax,[0 10 40 50 50 40 10 0], ...
        [5 5 5 rWall(end) -rWall(end) -5 -5 -5], ...
        [0.14 0.19 0.26],'EdgeColor','none');
    if k>1
        patch(ax,[10 40 40 10],[-5 -5 5 5],col(k,:), ...
            'FaceAlpha',0.18,'EdgeColor','none');
    end
    plot(ax,xWall,rWall,'Color',fg,'LineWidth',2.0);
    plot(ax,xWall,-rWall,'Color',fg,'LineWidth',2.0);
    plot(ax,[0 50],[0 0],':','Color',[0.40 0.48 0.58]);
    plot(ax,[10 10],[-5 5],'--','Color',muted,'LineWidth',0.8);
    plot(ax,[40 40],[-5 5],'--','Color',muted,'LineWidth',0.8);
    text(ax,25,6.35,sprintf('Gas heat: %.2f W',T.Qgas_W(k)), ...
        'Color',col(k,:),'HorizontalAlignment','center','FontSize',10,'FontWeight','bold');
    text(ax,25,-6.55,sprintf('Exit diameter: %.3f mm',T.Dexit_mm(k)), ...
        'Color',muted,'HorizontalAlignment','center','FontSize',9);
    % Particles move at a visually slowed speed proportional to the
    % effective exit velocity; not a spatial velocity field.
    px = 50*phase;
    py = interp1(xWall,rWall,px).*radial;
    particle(k) = scatter(ax,px,py,16,col(k,:),'filled', ...
        'MarkerEdgeColor','none');
    labelX = left(k)-0.018;
    labelW = width+0.036;
    putText(fig,[labelX 0.822 labelW 0.038],names{k},col(k,:),14,'bold');
    putText(fig,[labelX 0.785 labelW 0.033], ...
        sprintf('%.3f N | %.2f g/s | %.1f m/s', ...
        T.GrossThrust_N(k),1000*T.mdot_out_kg_s(k),V(k)),fg,11,'bold');
    putText(fig,[labelX 0.749 labelW 0.031], ...
        sprintf('PR %.4f | Exit %.2f K',T.PR(k),T.Tout_K(k)),muted,10,'normal');
end

% Lower three panels: direct confirmed data, not interpolated estimates.
labels = {'OFF','RF','HEATER'};
ax1=axes('Parent',fig,'Units','normalized','Position',[left(1) chartY width chartH],'PositionConstraint','innerposition');
b=bar(ax1,1:3,T.GrossThrust_N,0.63,'FaceColor','flat');
b.CData=col;
setupAxes(ax1,panel,fg,muted,labels);
putText(fig,[left(1)-0.015 0.467 width+0.030 0.035], ...
    'Confirmed gross thrust [N]',fg,12,'bold');
ylim(ax1,[0 1.25*max(T.GrossThrust_N)]);
labelBars(ax1,T.GrossThrust_N,'%.3f',fg);

ax2=axes('Parent',fig,'Units','normalized','Position',[left(2) chartY width chartH],'PositionConstraint','innerposition');
b2=bar(ax2,1:3,[T.Pcomp_W T.Psrc_W],0.63,'stacked');
b2(1).FaceColor=[0.20 0.58 0.85];
b2(2).FaceColor=[0.95 0.54 0.27];
setupAxes(ax2,panel,fg,muted,labels);
putText(fig,[left(2)-0.015 0.467 width+0.030 0.035], ...
    'Electrical power budget [W]',fg,12,'bold');
ylim(ax2,[0 1.30*max(T.Ptotal_W)]);
labelBars(ax2,T.Ptotal_W,'%.2f',fg);
% Manual color key, placed above the chart without changing axes size.
putText(fig,[left(2) 0.431 width/2 0.026], ...
    'Blue: Compressor',[0.37 0.72 1.00],9,'bold');
putText(fig,[left(2)+width/2 0.431 width/2 0.026], ...
    'Orange: Source',[1.00 0.63 0.36],9,'bold');


ax3=axes('Parent',fig,'Units','normalized','Position',[left(3) chartY width chartH],'PositionConstraint','innerposition');
b=bar(ax3,1:3,T.JetEta_pct,0.63,'FaceColor','flat');
b.CData=col;
setupAxes(ax3,panel,fg,muted,labels);
putText(fig,[left(3)-0.015 0.467 width+0.030 0.035], ...
    'Jet kinetic efficiency [%]',fg,12,'bold');
ylim(ax3,[0 100]);
labelBars(ax3,T.JetEta_pct,'%.2f%%',fg);

putText(fig,[0.03 0.018 0.94 0.036], ...
    'Steady CFD gross outlet thrust | Jet efficiency = jet kinetic power / input | Particles are illustrative', ...
    muted,9,'normal');
drawnow;

% Save a still image and create synchronized slow-motion replay.
pngFile=fullfile(folder,'M31_final_engine_comparison_v2.png');
mp4File=fullfile(folder,'M31_final_engine_animation_v2.mp4');
exportgraphics(fig,pngFile,'Resolution',180,'BackgroundColor',bg);

fps=24; duration=8;
writer=VideoWriter(mp4File,'MPEG-4');
writer.FrameRate=fps;
writer.Quality=95;
open(writer);
try
    for frame=1:fps*duration
        t=(frame-1)/fps;
        for k=1:3
            % 1 normalized transit per 1.5 s for the fastest case.
            q=mod(phase+t*(V(k)/max(V))/1.5,1);
            px=50*q;
            py=interp1(xWall,rWall,px).*radial;
            set(particle(k),'XData',px,'YData',py);
        end
        drawnow;
        writeVideo(writer,getframe(fig));
    end
    close(writer);
catch ME
    close(writer);
    rethrow(ME);
end
fprintf('\nSaved final comparison:\n%s\n%s\n',pngFile,mp4File);

function setupAxes(ax,panel,fg,muted,labels)
    set(ax,'Color',panel,'XColor',fg,'YColor',muted,'FontSize',10, ...
        'XTick',1:3,'XTickLabel',labels,'Box','on','Layer','top', ...
        'GridColor',muted,'GridAlpha',0.18);
    xlim(ax,[0.4 3.6]); grid(ax,'on');
end

function labelBars(ax,values,fmt,fg)
    offset=0.025*diff(ylim(ax));
    for m=1:numel(values)
        text(ax,m,values(m)+offset,sprintf(fmt,values(m)), ...
            'HorizontalAlignment','center','FontWeight','bold','Color',fg, ...
            'FontSize',10);
    end
end


function putText(fig,pos,str,c,fs,weight)
    annotation(fig,'textbox',pos,'String',str,'Color',c, ...
        'FontSize',fs,'FontWeight',weight,'Interpreter','none', ...
        'HorizontalAlignment','center','VerticalAlignment','middle', ...
        'Margin',0,'FitBoxToText','off','LineStyle','none');
end
