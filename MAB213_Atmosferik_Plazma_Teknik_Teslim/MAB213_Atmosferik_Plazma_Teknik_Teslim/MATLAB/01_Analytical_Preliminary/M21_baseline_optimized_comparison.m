%% M21 - Baseline vs optimized Simscape models
% Run in the project folder after saving both completed simulation outputs.
% Both thrust values refer to the 10 mm downstream port, not the throat.
% Geometry and tracers are illustrative, not CFD or measured plasma.
clearvars; clc; close all;
saveVideo = true; fps = 25; videoSeconds = 20;
files = {'Baseline_Engine_Animation_Data.mat','Optimized_Engine_Animation_Data.mat'};
vars = {'out_base','out_opt'};
labels = {'Baseline (S13)','Optimized (S12)'};
T02 = [321.389 318.301]; throat = [2.83 7.989];
names = {'T_opt','p_opt','Te_opt','pe_opt','mdot_opt','P_opt','v_opt','F_opt'};
raw = cell(2,8); tStart = -inf; tEnd = inf;
for k = 1:2
    assert(isfile(files{k}),'Missing %s. Run and save the corresponding model.',files{k});
    S = load(files{k},vars{k});
    assert(isfield(S,vars{k}),'Missing %s in %s.',vars{k},files{k});
    out = S.(vars{k});
    for j = 1:8
        raw{k,j} = out.get(names{j});
        ts = raw{k,j};
        assert(isa(ts,'timeseries') && ~isempty(ts.Time),'Invalid signal %s in %s.',names{j},files{k});
        tt = double(ts.Time(:));
        assert(all(isfinite(tt)) && max(tt)>=59.9,'Incomplete 60 s signal %s in %s.',names{j},files{k});
        tStart = max(tStart,min(tt)); tEnd = min(tEnd,max(tt));
    end
end
assert(tEnd>tStart && tStart<1,'No common full simulation interval.');
t = linspace(tStart,tEnd,fps*videoSeconds+1).';
D = struct([]); cp=1005; R=287; pamb=101325; A=7.854e-5;
for k=1:2
    Y=zeros(numel(t),8);
    for j=1:8, Y(:,j)=sampleSignal(raw{k,j},t); end
    assert(all(isfinite(Y(:))) && all(all(Y(:,1:4)>0)),'Invalid logged data.');
    D(k).T=Y(:,1); D(k).p=Y(:,2); D(k).Te=Y(:,3); D(k).pe=Y(:,4);
    D(k).mdot=Y(:,5); D(k).Pel=Y(:,6); D(k).v=Y(:,7); D(k).F=Y(:,8);
    m=max(Y(:,5),0)/1000;
    D(k).Pcomp=m*cp*(T02(k)-300)/0.9;
    D(k).Ptotal=D(k).Pel+D(k).Pcomp;
    D(k).eta=100*(0.5*m.*D(k).v.^2)./max(D(k).Ptotal,eps);
    D(k).TPR=1000*D(k).F./max(D(k).Ptotal,eps);
    % Check the same port-area momentum estimate used in S12/S13.
    vCheck=m.*R.*D(k).Te./(1000*D(k).pe*A);
    fCheck=m.*vCheck+(1000*D(k).pe-pamb)*A;
    if abs(vCheck(end)-D(k).v(end))>0.02*max(1,abs(vCheck(end))) || ...
            abs(fCheck(end)-D(k).F(end))>0.02*max(0.01,abs(fCheck(end)))
        warning('%s logged final v/F differs from the common 10 mm port formula. Check model code.',labels{k});
    end
end
%% Summary and time histories
Case=string(labels(:)); ThroatDiameter_mm=throat(:);
MassFlow_g_s=[D(1).mdot(end);D(2).mdot(end)];
ExitTemperature_K=[D(1).Te(end);D(2).Te(end)];
ExitPressure_kPa=[D(1).pe(end);D(2).pe(end)];
ExitVelocity_m_s=[D(1).v(end);D(2).v(end)];
Thrust_N=[D(1).F(end);D(2).F(end)];
PlasmaPower_W=[D(1).Pel(end);D(2).Pel(end)];
TotalPower_W=[D(1).Ptotal(end);D(2).Ptotal(end)];
Efficiency_pct=[D(1).eta(end);D(2).eta(end)];
TPR_N_kW=[D(1).TPR(end);D(2).TPR(end)];
Summary=table(Case,ThroatDiameter_mm,MassFlow_g_s,ExitTemperature_K,ExitPressure_kPa,ExitVelocity_m_s,Thrust_N,PlasmaPower_W,TotalPower_W,Efficiency_pct,TPR_N_kW);
disp(Summary); writetable(Summary,'Baseline_Optimized_Engine_Summary.csv');
for k=1:2
    H=table(t,D(k).T,D(k).p,D(k).Te,D(k).pe,D(k).mdot,D(k).Pel,D(k).Ptotal,D(k).v,D(k).F,D(k).eta, ...
        'VariableNames',{'Time_s','ChamberTemperature_K','ChamberPressure_kPa','ExitTemperature_K','ExitPressure_kPa','MassFlow_g_s','PlasmaPower_W','TotalPower_W','ExitVelocity_m_s','Thrust_N','Efficiency_pct'});
    H.Case=repmat(Case(k),height(H),1);
    if k==1, histories=H; else, histories=[histories;H]; end
end
writetable(histories,'Baseline_Optimized_Engine_Time_History.csv');
%% Dashboard with equal geometry scales and shared graph axes
fig=figure('Name','M21 - Baseline vs Optimized','Color',[.07 .09 .13], ...
    'Position',[60 60 1320 760],'Resize','off');
lay=tiledlayout(fig,3,2,'TileSpacing','compact','Padding','compact');
colors=[.95 .59 .25;.25 .75 .95]; phi=linspace(0,2*pi,70);
ax=gobjects(2,1); sc=gobjects(2,1); ht=gobjects(2,1); chamber=gobjects(2,1);
rng(21); n=220; phase=rand(n,1); radial=sqrt(rand(n,1)); theta=2*pi*rand(n,1);
lo=min([D(1).T;D(2).T]); hi=max([D(1).T;D(2).T]);
if hi<=lo, hi=lo+1; end
cmap=parula(256);
for k=1:2
    ax(k)=nexttile(lay,k,[2 1]); hold(ax(k),'on'); style(ax(k));
    view(ax(k),[-38 20]); axis(ax(k),'vis3d'); daspect(ax(k),[1 1 1]);
    xlim(ax(k),[-2 82]); ylim(ax(k),[-10 10]); zlim(ax(k),[-10 10]);
    xlabel(ax(k),'Axial distance [mm]'); ylabel(ax(k),'Y [mm]'); zlabel(ax(k),'Z [mm]');
    rt=throat(k)/2;
    tube(ax(k),0,10,5,5,phi,[.2 .5 .9]);
    chamber(k)=tube(ax(k),10,40,5,5,phi,colors(k,:));
    tube(ax(k),40,50,5,rt,phi,[.7 .75 .8]); tube(ax(k),50,54,rt,5,phi,[.7 .75 .8]);
    xx=[0 10 40 50 54]; rr=[5 5 5 rt 5];
    for j=1:5, plot3(ax(k),xx(j)*ones(size(phi)),rr(j)*cos(phi),rr(j)*sin(phi),'Color',[.8 .85 .9]); end
    text(ax(k),15,0,7,'HEATING','Color',[.9 .9 .9]);
    text(ax(k),42,0,7,sprintf('D = %.3g mm',throat(k)),'Color',[.9 .9 .9]);
    sc(k)=scatter3(ax(k),zeros(n,1),zeros(n,1),zeros(n,1),8,colors(k,:),'filled');
    ht(k)=title(ax(k),'','Color',[.92 .95 1],'FontSize',10);
end
axF=nexttile(lay,5); hold(axF,'on'); style(axF);
axP=nexttile(lay,6); hold(axP,'on'); style(axP);
for k=1:2
    plot(axF,t,D(k).F,'Color',colors(k,:),'LineWidth',1.5,'DisplayName',labels{k});
    plot(axP,t,D(k).Ptotal,'Color',colors(k,:),'LineWidth',1.5,'DisplayName',labels{k});
end
title(axF,'Estimated 10 mm port thrust [N]'); title(axP,'Estimated electrical power [W]');
xlabel(axF,'Simulation time [s]'); xlabel(axP,'Simulation time [s]');
for a=[axF axP], xlim(a,[tStart tEnd]); legend(a,'Location','best','TextColor',[.9 .9 .9],'Color',[.1 .14 .2]); end
cF=xline(axF,tStart,'--','Color',[.9 .9 .9],'HandleVisibility','off');
cP=xline(axP,tStart,'--','Color',[.9 .9 .9],'HandleVisibility','off');
sgtitle(lay,'S13 / S12 | Same downstream port estimate | Schematic tracers, not CFD','Color',[.92 .95 1]);
refV=max([1;D(1).v;D(2).v]); progress=zeros(numel(t),2);
playTime=(t-tStart)/(tEnd-tStart)*videoSeconds;
for k=1:2, progress(:,k)=cumtrapz(playTime,.18+max(D(k).v,0)/refV); end
if saveVideo
    writer=VideoWriter('M21_Baseline_Optimized_Comparison.mp4','MPEG-4'); writer.FrameRate=fps; writer.Quality=95;
    open(writer); guard=onCleanup(@()close(writer));
end
for i=1:numel(t)
    if ~isgraphics(fig), break; end
    for k=1:2
        xp=78*mod(phase+progress(i,k),1); rr=5*ones(n,1); rt=throat(k)/2;
        a=xp>=40 & xp<50; rr(a)=5+(rt-5)*(xp(a)-40)/10;
        a=xp>=50 & xp<54; rr(a)=rt+(5-rt)*(xp(a)-50)/4;
        a=xp>=54; rr(a)=5+.10*(xp(a)-54);
        ci=max(1,min(256,1+round(255*(D(k).T(i)-lo)/(hi-lo)))); hot=cmap(ci,:);
        C=repmat(hot,n,1); C(xp<10,:)=repmat([.2 .55 1],sum(xp<10),1);
        set(chamber(k),'FaceColor',hot);
        set(sc(k),'XData',xp,'YData',radial.*rr.*cos(theta),'ZData',radial.*rr.*sin(theta),'CData',C);
        ht(k).String={sprintf('%s | t = %.1f s',labels{k},t(i)), ...
            sprintf('T = %.1f K | mdot = %.3f g/s | v = %.2f m/s',D(k).T(i),D(k).mdot(i),D(k).v(i)), ...
            sprintf('F = %.4f N | P total = %.2f W | eta = %.3f%%',D(k).F(i),D(k).Ptotal(i),D(k).eta(i))};
    end
    cF.Value=t(i); cP.Value=t(i); drawnow;
    if ~isgraphics(fig), break; end
    if saveVideo, writeVideo(writer,getframe(fig)); end
end
if saveVideo, clear guard; end
%% Helpers
function y=sampleSignal(ts,t)
    x=double(ts.Time(:)); z=double(ts.Data(:));
    assert(numel(x)==numel(z),'Expected a scalar logged signal.');
    [x,ix]=unique(x,'last'); z=z(ix);
    if numel(x)==1, y=repmat(z,size(t)); else, y=interp1(x,z,t,'linear'); end
end
function h=tube(ax,x1,x2,r1,r2,phi,c)
    [X,R]=ndgrid([x1 x2],phi); rad=repmat([r1;r2],1,numel(phi));
    h=surf(ax,X,rad.*cos(R),rad.*sin(R),'FaceColor',c,'FaceAlpha',.25,'EdgeColor','none');
end
function style(ax)
    set(ax,'Color',[.09 .12 .17],'XColor',[.85 .88 .93],'YColor',[.85 .88 .93], ...
        'ZColor',[.85 .88 .93],'GridColor',[.5 .55 .6],'GridAlpha',.25);
    grid(ax,'on'); ax.Title.Color=[.92 .95 1];
end
out_base = sim('S13_baseline_visualization', ...
    'StopTime','60', ...
    'ReturnWorkspaceOutputs','on');

save('Baseline_Engine_Animation_Data.mat','out_base');
isfile('Baseline_Engine_Animation_Data.mat')
isfile('Optimized_Engine_Animation_Data.mat')
