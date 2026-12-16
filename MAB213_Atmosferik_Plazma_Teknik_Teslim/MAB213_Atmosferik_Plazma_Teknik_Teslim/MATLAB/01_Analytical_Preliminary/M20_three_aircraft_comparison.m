%% M20 - Synchronized three-aircraft mission comparison
% Replays M18 results; no new flight dynamics or aerodynamic calculations.
% Three independent chase views, not a literal formation flight.
% Aircraft shapes and visual pitch are schematic. No landing or mass closure.
clearvars; clc; close all;

%% 1. User settings
saveVideo = true;
fps = 25;
earlyVideoSeconds = 20;
cruiseVideoSeconds = 10;
videoFile = 'M20_Three_Aircraft_Comparison.mp4';

%% 2. Read saved M18 data
assert(isfile('Aircraft_Flight_Animation_Data.mat'), ...
    'Run M18 in this folder first: Aircraft_Flight_Animation_Data.mat missing.');
D = load('Aircraft_Flight_Animation_Data.mat');
cases = ["Plasma OFF"; "Plasma ON"; "Electric Propeller"];
[ok,idx] = ismember(cases,string(D.cases(:)));
assert(all(ok),'M18 data must contain all three propulsion cases.');
H = D.Flights(idx);
[ok,idxS] = ismember(cases,string(D.Summary.Case));
assert(all(ok),'Missing M18 summary cases.');
S = D.Summary(idxS,:);
tLift = S.LiftOffTime_s;
tCruise = tLift + D.transition;
tEnd = zeros(3,1);
for j=1:3
    assert(all(diff(H{j}.Time_s)>0),'Non-increasing M18 time.');
    tEnd(j)=H{j}.Time_s(end);
end
% Same clock for all aircraft; hold final sample after individual mission ends.
tEarly = max(tCruise); tFinal = max(tEnd);
tFrame = [linspace(0,tEarly,earlyVideoSeconds*fps), ...
    linspace(tEarly,tFinal,cruiseVideoSeconds*fps+1)];
tFrame(earlyVideoSeconds*fps+1)=[];
fields = {'Distance_m','Altitude_m','Speed_m_s','FlightPathAngle_deg', ...
    'Thrust_N','Power_kW','Energy_kWh','CruisePackSOC_pct'};
Y=cell(3,1); tReplay=cell(3,1); socMission=cell(3,1);
for j=1:3
    tReplay{j}=min(tFrame(:),tEnd(j));
    Y{j}=zeros(numel(tFrame),numel(fields));
    for k=1:numel(fields)
        Y{j}(:,k)=interp1(H{j}.Time_s,H{j}.(fields{k}),tReplay{j},'linear');
    end
    socMission{j}=100*(1-Y{j}(:,7)/S.MissionBatteryNominal_kWh(j));
end

%% 3. Dashboard layout
bg=[.055 .08 .13]; panel=[.09 .13 .19]; fg=[.92 .95 .99]; muted=[.65 .73 .82];
colors=[.26 .65 .96; 1 .56 .23; .94 .83 .29];
fig=figure('Name','M20 - Three Aircraft Comparison','Color',bg, ...
    'Position',[35 45 1280 760],'Resize','off','MenuBar','none','ToolBar','none', ...
    'NumberTitle','off','Renderer','opengl');
annotation(fig,'textbox',[.025 .936 .95 .055],'String', ...
    'THREE PROPULSION SYSTEMS | SYNCHRONIZED MISSION REPLAY', ...
    'Color',fg,'FontSize',18,'FontWeight','bold','EdgeColor','none','Interpreter','none');
clockText=annotation(fig,'textbox',[.025 .89 .95 .045],'String','', ...
    'Color',muted,'FontSize',11,'EdgeColor','none','Interpreter','none');
a=gobjects(3,1); plane=gobjects(3,1); runway=gobjects(3,1);
stripes=gobjects(3,22); hud=gobjects(3,1); info=gobjects(3,1);
for j=1:3
    left=.035+(j-1)*.325;
    a(j)=axes('Parent',fig,'Position',[left .51 .29 .34]);
    styleAxes(a(j),panel,fg); set(a(j),'ZColor',fg);
    view(a(j),[-35 22]); daspect(a(j),[1 1 1]);
    xlim(a(j),[-18 20]); ylim(a(j),[-15 15]); zlim(a(j),[-2 22]);
    axis(a(j),'manual');
    title(a(j),char(cases(j)),'Color',colors(j,:),'FontSize',12,'Interpreter','none');
    xlabel(a(j),'Relative x [m]'); zlabel(a(j),'Altitude [m]');
    plane(j)=hgtransform('Parent',a(j));
    buildPlane(plane(j),cases(j),colors(j,:));
    runway(j)=patch(a(j),nan(1,4),nan(1,4),nan(1,4),[.25 .28 .32], ...
        'EdgeColor',[.55 .58 .63]);
    for k=1:22
        stripes(j,k)=plot3(a(j),nan,nan,nan,'w-','LineWidth',1.2);
    end
    hud(j)=axes('Parent',fig,'Position',[left .305 .29 .16]);
    axis(hud(j),[0 1 0 1]); axis(hud(j),'off');
    info(j)=text(hud(j),.02,.98,'','Color',fg,'FontSize',10, ...
        'VerticalAlignment','top','Interpreter','none','FontName','FixedWidth');
end

%% 4. Actual M18 time histories (moving markers)
% Early flight gets its own time scale; whole mission for energy and reserve.
plotFields={'Altitude_m','Power_kW','Energy_kWh','CruisePackSOC_pct'};
plotTitles={'Early altitude','Early electrical power','Mission energy','M16 cruise-only pack SOC'};
yLabels={'Altitude [m]','Power [kW]','Energy [kWh]','Nominal SOC [%]'};
pa=gobjects(4,1); markers=gobjects(4,3);
for k=1:4
    pa(k)=axes('Parent',fig,'Position',[.065+(k-1)*.245 .08 .19 .18]);
    styleAxes(pa(k),panel,fg);
    for j=1:3
        tt=H{j}.Time_s; yy=H{j}.(plotFields{k});
        if k>2, tt=tt/60; end
        plot(pa(k),tt,yy,'Color',colors(j,:),'LineWidth',1.4);
        markers(k,j)=plot(pa(k),tt(1),yy(1),'o','MarkerSize',5, ...
            'MarkerFaceColor',colors(j,:),'MarkerEdgeColor',fg,'HandleVisibility','off');
    end
    title(pa(k),plotTitles{k},'Color',fg,'FontSize',10);
    ylabel(pa(k),yLabels{k});
    if k<=2
        xlim(pa(k),[0 tEarly]); xlabel(pa(k),'Time [s]');
    else
        xlim(pa(k),[0 tFinal/60]); xlabel(pa(k),'Time [min]');
    end
end
ylim(pa(1),[0 max(165,1.05*max(cellfun(@(q)max(q.Altitude_m),H)))]);
ylim(pa(2),[0 1.1*max(S.MaxPower_kW)]);
ylim(pa(3),[0 1.1*max(S.MissionEnergy_kWh)]);
ylim(pa(4),[min(0,min(S.CruisePackFinalSOC_pct)-5) 105]);
yline(pa(4),20,'--','Reserve','Color',muted,'HandleVisibility','off');
annotation(fig,'textbox',[.025 .008 .95 .035],'String', ...
    'Independent chase views | M18 point-mass replay | Mission energy demand, not battery-limited flight | No landing or mass closure', ...
    'Color',muted,'FontSize',9,'EdgeColor','none','Interpreter','none');

%% 5. Render all aircraft on the same simulation clock
if saveVideo
    writer=VideoWriter(videoFile,'MPEG-4'); writer.FrameRate=fps; writer.Quality=90;
    open(writer);
end
framesDone=0;
try
    for i=1:numel(tFrame)
        if ~isgraphics(fig), break; end
        ti=tFrame(i);
        if ti<=tEarly, clockMode='Early flight (expanded)'; else, clockMode='Cruise (accelerated)'; end
        set(clockText,'String',sprintf('Mission clock: %06.1f s  |  %.2f min  |  %s  |  Generic 600 kg aircraft',ti,ti/60,clockMode));
        for j=1:3
            r=Y{j}(i,:); tj=tReplay{j}(i); x=r(1); h=max(r(2),0);
            gam=r(4);
            set(plane(j),'Matrix',makehgtform('translate',[0 0 h+1.25])* ...
                makehgtform('yrotate',-gam*pi/180));
            zlim(a(j),[max(-2,h-10) max(22,h+12)]);
            % Draw the 300 m modeled roll target, translated by actual position.
            runwayLength=300;
            ll=max(-18,-x); rr=min(20,runwayLength-x);
            if rr>ll
                set(runway(j),'XData',[ll rr rr ll],'YData',[-9 -9 9 9], ...
                    'ZData',[0 0 0 0],'Visible','on');
            else
                set(runway(j),'Visible','off');
            end
            for k=1:22
                aa=max(-18,(k-1)*14-x); bb=min([20,(k-1)*14+7-x,runwayLength-x]);
                if rr>ll && bb>aa
                    set(stripes(j,k),'XData',[aa bb],'YData',[0 0],'ZData',[.03 .03]);
                else
                    set(stripes(j,k),'XData',nan,'YData',nan,'ZData',nan);
                end
            end
            if ti>=tEnd(j)
                phase='MISSION END (held)';
            elseif ti<tLift(j)
                phase='GROUND ROLL';
            elseif ti<tCruise(j)
                phase='CLIMB / TRANSITION';
            else
                phase='CRUISE';
            end
            txt=sprintf(['%s\nV %6.1f km/h | h %6.1f m\nDistance %7.3f km | F %6.1f N\n' ...
                'P %7.2f kW | E %7.3f kWh\nSOC mission %5.1f%% | M16 %5.1f%%\nMission pack %6.1f kg'], ...
                phase,r(3)*3.6,h,x/1000,r(5),r(6),r(7),socMission{j}(i),r(8),S.MissionBatteryMass_kg(j));
            set(info(j),'String',txt);
            if r(8)<20, set(info(j),'Color',colors(j,:)); else, set(info(j),'Color',fg); end
            vals=[h,r(6),r(7),r(8)];
            for k=1:4
                if k<=2 && tj>tEarly
                    set(markers(k,j),'Visible','off');
                else
                    xx=tj; if k>2, xx=tj/60; end
                    set(markers(k,j),'XData',xx,'YData',vals(k),'Visible','on');
                end
            end
        end
        drawnow;
        if ~isgraphics(fig), break; end
        if saveVideo, writeVideo(writer,getframe(fig)); else, pause(1/fps); end
        framesDone=i;
    end
catch ME
    if saveVideo, close(writer); end
    rethrow(ME);
end
if saveVideo
    close(writer);
    if framesDone==numel(tFrame)
        fprintf('Video saved: %s\n',videoFile);
    else
        fprintf('Playback stopped early; video may be incomplete: %s\n',videoFile);
    end
end
fprintf('M18 mission comparison (no new simulation):\n');
disp(S(:,{'Case','LiftOffTime_s','MissionEnergy_kWh','MissionBatteryMass_kg','CruisePackFinalSOC_pct','Distance_km'}));
fprintf('M18 mission packs are sized for a nominal 20%% reserve; M16 cruise-only packs are not.\n');

%% Local helper functions (same generic geometry as M19)
function styleAxes(ax,panel,fg)
    set(ax,'Color',panel,'XColor',fg,'YColor',fg,'GridAlpha',.2,'FontSize',9);
    hold(ax,'on'); grid(ax,'on');
end
function buildPlane(parent,selectedCase,cyan)
    % Body points along +x; dimensions are illustrative, in metres.
    theta=linspace(0,2*pi,40); xs=[-3.7 -3.1 -1.8 .3 1.7 2.6 3.2];
    rad=[.08 .25 .47 .53 .49 .34 .025];
    X=repmat(xs(:),1,numel(theta)); Y=rad(:)*cos(theta); Z=rad(:)*sin(theta);
    surf(X,Y,Z,'Parent',parent,'FaceColor',[.86 .89 .93],'EdgeColor','none');
    % Canopy, wing and tail surfaces.
    [a,b,c]=ellipsoid(.6,0,.45,1.15,.43,.38,24);
    surf(a,b,c,'Parent',parent,'FaceColor',[.15 .40 .60],'EdgeColor','none');
    for s=[-1 1]
        patch('Parent',parent,'XData',[1.0 .05 -1.3 -1.7],...
            'YData',s*[.35 5 5 .35],'ZData',[0 .25 .25 0],...
            'FaceColor',[.76 .82 .88],'EdgeColor',[.5 .58 .65]);
        patch('Parent',parent,'XData',[-2.2 -2.75 -3.65 -3.55],...
            'YData',s*[.15 1.75 1.75 .15],'ZData',[.2 .28 .28 .2],...
            'FaceColor',[.73 .80 .87],'EdgeColor',[.5 .58 .65]);
    end
    patch('Parent',parent,'XData',[-2.25 -3.03 -3.65 -3.55],...
        'YData',[0 0 0 0],'ZData',[.22 1.52 1.52 .22],...
        'FaceColor',[.76 .82 .88],'EdgeColor',[.5 .58 .65]);
    % Landing gear and wheels.
    gear=[.15 -1.1; .15 1.1; 2.15 0];
    for k=1:3
        xx=gear(k,1); yy=gear(k,2);
        line('Parent',parent,'XData',[xx xx],'YData',[yy*.35 yy],...
            'ZData',[-.25 -1.02],'Color',[.65 .65 .65],'LineWidth',2);
        [a,b,c]=ellipsoid(xx,yy,-1.02,.23,.12,.23,16);
        surf(a,b,c,'Parent',parent,'FaceColor',[.08 .09 .10],'EdgeColor','none');
    end
    if selectedCase=="Electric Propeller"
        % Illustrative propeller disk, not blade-resolved aerodynamics.
        patch('Parent',parent,'XData',3.25+0*theta,'YData',.85*cos(theta),...
            'ZData',.85*sin(theta),'FaceColor',cyan,'FaceAlpha',.18,'EdgeColor',cyan);
    else
        % Illustrative aft duct / exhaust indication.
        [a,b,c]=cylinder([.23 .23],32);
        surf(-3.7-.45*c,a,b,'Parent',parent,'FaceColor',[.35 .4 .48],'EdgeColor','none');
    end
end
