%% M17 - Optimized Engine Animation
% Data-driven dashboard using S12 Simscape outputs.
% Particle motion and chamber shape are schematic, NOT CFD results.
% Run from the project folder containing S12 and/or the saved MAT file.
clearvars; clc; close all;

saveVideo = true;
videoName = 'Optimized_Engine_Dashboard.mp4';
frameRate = 25;
videoDuration = 20; % playback seconds, not physical simulation time

%% 1. Load logged simulation data
matFile = 'Optimized_Engine_Animation_Data.mat';
if isfile(matFile)
    S = load(matFile,'out_opt');
    assert(isfield(S,'out_opt'),'MAT file must contain out_opt.');
    out_opt = S.out_opt;
else
    out_opt = sim('S12_optimized_visualization', ...
        'ReturnWorkspaceOutputs','on');
    save(matFile,'out_opt');
end
names = {'T_opt','p_opt','Te_opt','pe_opt','mdot_opt','P_opt','v_opt','F_opt'};
raw = cell(size(names));
for j = 1:numel(names)
    try
        raw{j} = out_opt.get(names{j});
    catch
        error('Missing signal %s. Check the S12 To Workspace variable name.',names{j});
    end
    assert(isa(raw{j},'timeseries') && ~isempty(raw{j}.Time), ...
        'Signal %s must be a nonempty Timeseries.',names{j});
end

% Use the shared time interval of all nonconstant logged signals.
starts = []; stops = [];
for j = 1:numel(raw)
    tt = double(raw{j}.Time(:));
    if numel(unique(tt)) > 1
        starts(end+1) = min(tt); %#ok<SAGROW>
        stops(end+1) = max(tt); %#ok<SAGROW>
    end
end
assert(~isempty(starts),'No time-varying logged data found.');
tStart = max(starts); tEnd = min(stops);
assert(tEnd > tStart,'Logged signals have no common time interval.');
if tEnd < 59.9
    warning('Logged data ends at %.4g s, not the planned 60 s.',tEnd);
end
t = linspace(tStart,tEnd,round(frameRate*videoDuration)+1).';
Y = zeros(numel(t),numel(names));
for j = 1:numel(names)
    Y(:,j) = sampleSignal(raw{j},t);
end
T = Y(:,1); p = Y(:,2); Te = Y(:,3); pe = Y(:,4);
mdot = Y(:,5); Pel = Y(:,6); ve = Y(:,7); F = Y(:,8);
assert(all(isfinite(Y(:))),'Nonfinite logged values found.');
assert(all(T>0 & Te>0 & p>0 & pe>0),'Invalid absolute temperature or pressure. Check units.');

% Same compressor estimate as the S11 performance block.
cp = 1005; T01 = 300; T02 = 318.301; eta_m = 0.9; eta_th = 0.6;
Pcomp = max(mdot,0)/1000*cp*(T02-T01)/eta_m;
Ptotal = Pel + Pcomp;
Qth = eta_th*Pel;

%% 2. Build the dashboard
fig = figure('Name','M17 - Optimized Plasma Engine','Color',[0.07 0.09 0.13], ...
    'Position',[80 80 1200 720],'Resize','off');
lay = tiledlayout(fig,3,3,'TileSpacing','compact','Padding','compact');
ax = nexttile(lay,1,[3 2]); hold(ax,'on');
styleAxes(ax);
view(ax,[-36 19]); grid(ax,'on');
xlim(ax,[-3 82]); ylim(ax,[-12 12]); zlim(ax,[-12 12]);
daspect(ax,[1 1 1]); axis(ax,'vis3d');
xlabel(ax,'Axial distance [mm]'); ylabel(ax,'Y [mm]'); zlabel(ax,'Z [mm]');

% Geometry: illustrative converging nozzle; S12 uses a local restriction
% followed by a 10 mm port. The 7.989 mm throat is NOT the measured port.
rCh = 5; rThroat = 7.989/2;
phi = linspace(0,2*pi,70);
makeTube(ax,0,10,rCh,rCh,phi,[0.15 0.48 0.88],0.22);
ch = makeTube(ax,10,40,rCh,rCh,phi,[0.85 0.55 0.12],0.28);
makeTube(ax,40,50,rCh,rThroat,phi,[0.65 0.71 0.8],0.23);
makeTube(ax,50,54,rThroat,rCh,phi,[0.65 0.71 0.8],0.16);
for ii = 1:5
    xx = [0 10 40 50 54]; rr = [rCh rCh rCh rThroat rCh];
    plot3(ax,xx(ii)*ones(size(phi)),rr(ii)*cos(phi),rr(ii)*sin(phi), ...
        'Color',[0.72 0.80 0.92],'LineWidth',1);
end
text(ax,4,0,7,'AIR INLET','Color',[0.4 0.7 1],'FontWeight','bold');
text(ax,21,0,7,'HEATING CHAMBER','Color',[1 0.78 0.36],'FontWeight','bold');
text(ax,44,0,7,'RESTRICTION','Color',[0.85 0.9 1],'FontWeight','bold');
text(ax,61,0,7,'OUTLET FLOW','Color',[0.85 0.9 1],'FontWeight','bold');

% The colors use logged chamber temperature. No spatial temperature field
% is claimed. Particle locations are deterministic illustrative tracers.
cmap = parula(256); colormap(ax,cmap);
lo = floor(min(T)/5)*5; hi = ceil(max(T)/5)*5;
if hi <= lo, hi = lo+5; end
clim(ax,[lo hi]);
cb = colorbar(ax,'southoutside'); cb.Color = [0.88 0.91 0.96];
cb.Label.String = 'Logged chamber-port temperature [K]';
rng(17,'twister'); n = 300;
phase = rand(n,1); radial = sqrt(rand(n,1)); theta = 2*pi*rand(n,1);
particles = scatter3(ax,zeros(n,1),zeros(n,1),zeros(n,1),10, ...
    repmat([0.3 0.6 1],n,1),'filled');
particles.MarkerFaceAlpha = 0.72;

axT = nexttile(lay,3); hold(axT,'on'); styleAxes(axT);
plot(axT,t,T,'Color',[1 0.7 0.25],'LineWidth',1.5);
plot(axT,t,Te,'Color',[0.32 0.73 1],'LineWidth',1.4);
ylabel(axT,'Temperature [K]'); title(axT,'Temperature');
legend(axT,{'Chamber port','Outlet'},'Location','best','TextColor',[0.9 0.9 0.9],'Color',[0.12 0.15 0.2]);
axF = nexttile(lay,6); hold(axF,'on'); styleAxes(axF);
plot(axF,t,F,'Color',[0.32 0.84 0.65],'LineWidth',1.5);
ylabel(axF,'Thrust [N]'); title(axF,'Estimated static thrust');
axP = nexttile(lay,9); hold(axP,'on'); styleAxes(axP);
plot(axP,t,Ptotal,'Color',[0.32 0.73 1],'LineWidth',1.5);
plot(axP,t,Pel,'Color',[1 0.7 0.25],'LineWidth',1.3);
ylabel(axP,'Power [W]'); title(axP,'Electrical power'); xlabel(axP,'Simulation time [s]');
legend(axP,{'Total (estimated)','Plasma electrical'},'Location','best','TextColor',[0.9 0.9 0.9],'Color',[0.12 0.15 0.2]);
axs = [axT axF axP]; cursors = gobjects(1,3);
for j = 1:3
    xlim(axs(j),[tStart tEnd]); grid(axs(j),'on');
    cursors(j) = xline(axs(j),tStart,'--','Color',[0.9 0.9 0.9]);
end
hTitle = title(ax,'','Color',[0.94 0.96 1],'FontSize',11,'FontWeight','bold');

%% 3. Animate and optionally save MP4
% Speed mapping below is for visible playback, not physical particle tracking.
refV = max(max(abs(ve)),1);
visualRate = 0.22 + 1.25*max(ve,0)/refV;
visualTime = (t-tStart)/(tEnd-tStart)*videoDuration;
progress = cumtrapz(visualTime,visualRate);
if saveVideo
    writer = VideoWriter(videoName,'MPEG-4');
    writer.FrameRate = frameRate; writer.Quality = 95;
    open(writer);
    cleanupWriter = onCleanup(@() close(writer));
end
for i = 1:numel(t)
    if ~isgraphics(fig), break; end
    xp = 78*mod(phase+progress(i),1);
    radius = rCh*ones(n,1);
    nozzle = xp>=40 & xp<50;
    radius(nozzle) = rCh+(rThroat-rCh)*(xp(nozzle)-40)/10;
    expansion = xp>=50 & xp<54;
    radius(expansion) = rThroat+(rCh-rThroat)*(xp(expansion)-50)/4;
    jet = xp>=54;
    radius(jet) = rCh+0.11*(xp(jet)-54);
    yp = radial.*radius.*cos(theta); zp = radial.*radius.*sin(theta);
    idxColor = max(1,min(256,1+round(255*(T(i)-lo)/(hi-lo))));
    hot = cmap(idxColor,:);
    colors = repmat(hot,n,1); colors(xp<10,:) = repmat([0.22 0.57 1],sum(xp<10),1);
    set(ch,'FaceColor',hot);
    set(particles,'XData',xp,'YData',yp,'ZData',zp,'CData',colors);
    for j = 1:3, cursors(j).Value = t(i); end
    hTitle.String = {sprintf('OPTIMIZED ELECTROTHERMAL ENGINE | t = %.2f s',t(i)), ...
        sprintf('T = %.2f K | Te = %.2f K | p = %.2f kPa | pe = %.3f kPa',T(i),Te(i),p(i),pe(i)), ...
        sprintf('Flow = %.3f g/s | v = %.2f m/s | F = %.3f N',mdot(i),ve(i),F(i)), ...
        sprintf('Electrical = %.2f W | Thermal = %.2f W | Total = %.2f W',Pel(i),Qth(i),Ptotal(i)), ...
        'Schematic geometry and tracer motion; not CFD'};
    drawnow;
    if ~isgraphics(fig), break; end
    if saveVideo, writeVideo(writer,getframe(fig)); end
end
if saveVideo
    clear cleanupWriter;
    fprintf('Video saved: %s\n',fullfile(pwd,videoName));
end

%% 4. Export numerical dashboard data
Results = table(t,T,p,Te,pe,mdot,Pel,Qth,Pcomp,Ptotal,ve,F, ...
    'VariableNames',{'Time_s','ChamberTemperature_K','ChamberPressure_kPa', ...
    'ExitTemperature_K','ExitPressure_kPa','MassFlow_g_s','PlasmaPower_W', ...
    'ThermalPower_W','EstimatedCompressorPower_W','EstimatedTotalPower_W', ...
    'ExitVelocity_m_s','EstimatedThrust_N'});
writetable(Results,'Optimized_Engine_Animation_Results.csv');
disp('Final logged performance:'); disp(Results(end,:));

%% Local functions
function y = sampleSignal(ts,t)
    tt = double(ts.Time(:)); yy = double(squeeze(ts.Data));
    assert(isvector(yy) && numel(yy)==numel(tt),'Expected a scalar timeseries.');
    [tt,idx] = unique(tt,'last'); yy = yy(:); yy = yy(idx);
    if numel(tt)==1
        y = repmat(yy(1),size(t));
    else
        y = interp1(tt,yy,t,'linear');
    end
end
function h = makeTube(ax,x0,x1,r0,r1,phi,color,alpha)
    x = [x0*ones(size(phi));x1*ones(size(phi))];
    r = [r0;r1];
    h = surf(ax,x,r*cos(phi),r*sin(phi),'FaceColor',color, ...
        'FaceAlpha',alpha,'EdgeColor','none');
end
function styleAxes(ax)
    ax.Color = [0.09 0.12 0.17];
    ax.XColor = [0.8 0.84 0.9]; ax.YColor = ax.XColor;
    ax.ZColor = ax.XColor; ax.GridColor = [0.65 0.72 0.82];
    ax.GridAlpha = 0.22; ax.Title.Color = [0.92 0.94 0.98];
    ax.FontSize = 10;
end
