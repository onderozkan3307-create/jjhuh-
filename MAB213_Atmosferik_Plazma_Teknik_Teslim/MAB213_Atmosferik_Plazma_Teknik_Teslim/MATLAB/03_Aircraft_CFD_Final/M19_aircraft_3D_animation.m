%% M19 - 3D aircraft mission replay from M18
% Point-mass replay; aircraft shape and attitude are illustrative.
% No Aerospace Toolbox or external aircraft models required.
clearvars; clc; close all;

%% 1. User settings
selectedCase = "Electric Propeller";  % "Plasma OFF", "Plasma ON", "Electric Propeller"
saveVideo = true;
fps = 25;
earlyVideoSeconds = 20;
cruiseVideoSeconds = 10;

%% 2. Load the actual M18 output (no rerun of flight dynamics)
assert(isfile('Aircraft_Flight_Animation_Data.mat'), ...
    'M18 output missing. Run M18 in this folder first.');
D = load('Aircraft_Flight_Animation_Data.mat');
j = find(string(D.cases)==selectedCase,1);
assert(~isempty(j),'Unknown selectedCase.');
H = D.Flights{j};
S = D.Summary(j,:);
t = H.Time_s(:);
assert(all(diff(t)>0),'M18 time must be strictly increasing.');
tLift = S.LiftOffTime_s;
tCruise = tLift + D.transition;
tEnd = t(end);
% Preserve the early dynamics in the video; accelerate the long cruise.
tFrame = [linspace(0,tCruise,earlyVideoSeconds*fps), ...
    linspace(tCruise,tEnd,cruiseVideoSeconds*fps+1)];
tFrame(earlyVideoSeconds*fps+1)=[];
fields = {'Distance_m','Altitude_m','Speed_m_s','FlightPathAngle_deg', ...
    'Thrust_N','Drag_N','Lift_N','Power_kW','Acceleration_m_s2', ...
    'Energy_kWh','CruisePackSOC_pct'};
Y=zeros(numel(tFrame),numel(fields));
for k=1:numel(fields)
    Y(:,k)=interp1(t,H.(fields{k}),tFrame(:),'linear');
end
% Two battery metrics: M16 cruise-only pack and M18 sized mission pack.
packSOC=100*(1-Y(:,10)/S.MissionBatteryNominal_kWh);

%% 3. Build the dashboard
bg=[0.055 0.08 0.13]; panel=[0.09 0.13 0.19]; fg=[0.90 0.94 0.99];
cyan=[0.25 0.75 0.95]; orange=[1 0.65 0.23]; green=[0.35 0.85 0.60];
fig=figure('Name','M19 - Aircraft Mission Replay','Color',bg,...
    'Position',[50 50 1280 760],'MenuBar','none','ToolBar','none',...
    'Resize','off','NumberTitle','off','Renderer','opengl');
annotation(fig,'textbox',[.025 .925 .95 .06],'String',...
    "AIRCRAFT FLIGHT SIMULATION  |  "+selectedCase,...
    'Color',fg,'FontSize',20,'FontWeight','bold','EdgeColor','none',...
    'Interpreter','none');
ax=axes('Parent',fig,'Position',[.035 .39 .62 .51]);
set(ax,'Color',panel,'XColor',fg,'YColor',fg,'ZColor',fg,...
    'GridColor',[.6 .7 .8],'GridAlpha',.2); hold(ax,'on'); grid(ax,'on');
view(ax,[-35 22]); daspect(ax,[1 1 1]);
xlim(ax,[-18 20]); ylim(ax,[-15 15]); zlim(ax,[-2 22]);
% World altitude is retained; x coordinate is relative to the moving camera.
xlabel(ax,'Relative axial position [m]'); ylabel(ax,'Lateral [m]'); zlabel(ax,'Altitude [m]');
% Aircraft geometry (local coordinates, generic light aircraft).
plane=hgtransform('Parent',ax);
buildPlane(plane,selectedCase,cyan);
% Runway segment clipped to camera window. 300 m is the modeled roll target.
runwayLength=300;
runway=patch(ax,nan(1,4),nan(1,4),nan(1,4),[.25 .28 .32],...
    'EdgeColor',[.55 .58 .63]);
stripes=gobjects(22,1);
for k=1:numel(stripes)
    stripes(k)=plot3(ax,nan,nan,nan,'w-','LineWidth',1.4);
end
track=plot3(ax,nan,nan,nan,'Color',cyan,'LineWidth',1.8);
% Set fixed axes so that camera tracking does not autoscale the aircraft.
axis(ax,'manual');

% Flight instruments (text in a dedicated axes for robust video capture).
aHUD=axes('Parent',fig,'Position',[.69 .39 .29 .51],'Color',panel);
axis(aHUD,[0 1 0 1]); axis(aHUD,'off'); hold(aHUD,'on');
text(aHUD,.02,.99,'FLIGHT INSTRUMENTS','Color',fg,'FontWeight','bold',...
    'FontSize',14,'VerticalAlignment','top');
labels={'Phase','Mission time','Speed','Altitude','Distance','Path angle', ...
    'Net thrust','Drag','Electrical power','Energy used','Mission pack SOC','M16 cruise pack SOC'};
values=gobjects(numel(labels),1);
for k=1:numel(labels)
    yy=.89-(k-1)*.069;
    text(aHUD,.02,yy,labels{k},'Color',[.65 .73 .82],'FontSize',10,...
        'VerticalAlignment','middle','Interpreter','none');
    values(k)=text(aHUD,.99,yy,'--','Color',fg,'FontSize',11,...
        'FontWeight','bold','HorizontalAlignment','right','Interpreter','none');
end
status=text(aHUD,.02,.035,'','Color',orange,'FontSize',9,'Interpreter','none');

% Three small real-data graphs with moving markers.
ax1=axes('Parent',fig,'Position',[.055 .115 .275 .22]);
ax2=axes('Parent',fig,'Position',[.385 .115 .275 .22]);
ax3=axes('Parent',fig,'Position',[.715 .115 .25 .22]);
styleAxes(ax1,panel,fg); styleAxes(ax2,panel,fg); styleAxes(ax3,panel,fg);
plot(ax1,t/60,H.Altitude_m,'Color',cyan,'LineWidth',1.5);
pt1=plot(ax1,0,0,'o','MarkerFaceColor',cyan,'MarkerEdgeColor',fg);
ylabel(ax1,'Altitude [m]'); xlabel(ax1,'Time [min]'); ylim(ax1,[0 165]);
plot(ax2,t/60,H.Power_kW,'Color',orange,'LineWidth',1.5);
pt2=plot(ax2,0,H.Power_kW(1),'o','MarkerFaceColor',orange,'MarkerEdgeColor',fg);
ylabel(ax2,'Electrical power [kW]'); xlabel(ax2,'Time [min]');
ylim(ax2,[0 1.1*max(H.Power_kW)]);
socCruiseLine=plot(ax3,t/60,H.CruisePackSOC_pct,'Color',orange,'LineWidth',1.5);
socMissionLine=plot(ax3,t/60,100*(1-H.Energy_kWh/S.MissionBatteryNominal_kWh),...
    'Color',green,'LineWidth',1.5);
yline(ax3,20,'--','Reserve','Color',fg,'HandleVisibility','off');
pt3=plot(ax3,0,100,'o','MarkerFaceColor',orange,'MarkerEdgeColor',fg);
pt4=plot(ax3,0,100,'o','MarkerFaceColor',green,'MarkerEdgeColor',fg);
ylabel(ax3,'Nominal SOC [%]'); xlabel(ax3,'Time [min]');
ylim(ax3,[min(0,min(H.CruisePackSOC_pct)-5) 105]);
legend(ax3,[socCruiseLine socMissionLine],{'M16 cruise pack','M18 mission pack'},'TextColor',fg,...
    'Color',panel,'Location','southwest','FontSize',8,'AutoUpdate','off');
for a=[ax1 ax2 ax3], xlim(a,[0 tEnd/60]); end
annotation(fig,'textbox',[.025 .005 .95 .045],'String', ...
    'Point-mass simulation replay | Generic aircraft mesh | Path angle used as visual pitch | No landing modeled',...
    'Color',[.65 .73 .82],'EdgeColor','none','FontSize',9,'Interpreter','none');

%% 4. Animate and optionally save MP4
if saveVideo
    fileName=char("M19_"+replace(selectedCase," ","_")+"_Flight.mp4");
    writer=VideoWriter(fileName,'MPEG-4'); writer.FrameRate=fps; writer.Quality=90;
    open(writer);
end
try
    for i=1:numel(tFrame)
        if ~isgraphics(fig), break; end
        ti=tFrame(i); x=Y(i,1); h=max(Y(i,2),0); V=Y(i,3); gam=Y(i,4);
        % Flight path angle is only an illustrative pitch, not a 6-DOF attitude.
        set(plane,'Matrix',makehgtform('translate',[0 0 h+1.25])*...
            makehgtform('yrotate',-gam*pi/180));
        % Zoom around aircraft altitude during climb, keeping metric aspect.
        zlim(ax,[max(-2,h-10) max(22,h+12)]);
        title(ax,sprintf('Chase view | x = %.2f km',x/1000),'Color',fg);
        left=max(-18,-x); right=min(20,runwayLength-x);
        if right>left
            set(runway,'XData',[left right right left],...
                'YData',[-9 -9 9 9],'ZData',[0 0 0 0],'Visible','on');
        else
            set(runway,'Visible','off');
        end
        for k=1:numel(stripes)
            a=(k-1)*14-x; b=min(a+7,runwayLength-x);
            a=max(a,-18); b=min(b,20);
            if b>a && a<runwayLength-x && right>left
                set(stripes(k),'XData',[a b],'YData',[0 0],'ZData',[.03 .03]);
            else
                set(stripes(k),'XData',nan,'YData',nan,'ZData',nan);
            end
        end
        % Short segment of actual trajectory behind the aircraft.
        mask=H.Distance_m>=x-18 & H.Time_s<=ti;
        set(track,'XData',[H.Distance_m(mask)-x;0],...
            'YData',zeros(nnz(mask)+1,1),'ZData',[H.Altitude_m(mask);h]+1.25);
        if ti<tLift, phase='Ground roll'; elseif ti<tCruise, phase='Climb / transition'; else, phase='Cruise'; end
        txt={phase,sprintf('%.1f s',ti),sprintf('%.1f km/h',V*3.6),...
            sprintf('%.1f m',h),sprintf('%.3f km',x/1000),sprintf('%.2f deg',gam),...
            sprintf('%.1f N',Y(i,5)),sprintf('%.1f N',Y(i,6)),...
            sprintf('%.2f kW',Y(i,8)),sprintf('%.3f kWh',Y(i,10)),...
            sprintf('%.1f %%',packSOC(i)),sprintf('%.1f %%',Y(i,11))};
        for k=1:numel(values), set(values(k),'String',txt{k}); end
        if Y(i,11)<20
            set(values(12),'Color',orange);
            set(status,'String','M16 pack below 20% reserve');
        else
            set(values(12),'Color',fg); set(status,'String','Idealized mission; no mass closure');
        end
        set(pt1,'XData',ti/60,'YData',h);
        set(pt2,'XData',ti/60,'YData',Y(i,8));
        set(pt3,'XData',ti/60,'YData',Y(i,11));
        set(pt4,'XData',ti/60,'YData',packSOC(i));
        drawnow;
        if saveVideo, writeVideo(writer,getframe(fig)); else, pause(1/fps); end
    end
catch ME
    if saveVideo, close(writer); end
    rethrow(ME);
end
if saveVideo, close(writer); fprintf('Video saved: %s\n',fileName); end
fprintf('Modeled mission energy: %.3f kWh\n',S.MissionEnergy_kWh);
fprintf('Mission pack mass: %.2f kg; remaining mass: %.2f kg\n',S.MissionBatteryMass_kg,S.RemainingMass_kg);
fprintf('This animation is not evidence of flight feasibility.\n');

%% Local functions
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
