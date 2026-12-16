
% M08 - Plasma Engine 3D Animation
% Uses recorded Simscape simulation results

close all;
rng(1);

%% Simulation data
t = linspace(0,60,600);

T = getSignal(out.T_anim,t);
P = getSignal(out.P_anim,t);
v = getSignal(out.v_anim,t);
F = getSignal(out.F_anim,t);

%% Create figure
fig = figure('Name','Plasma Jet Engine 3D');
ax = axes(fig);
hold(ax,'on');
grid(ax,'on');
axis(ax,'equal');

xlim(ax,[-5 75]);
ylim(ax,[-9 9]);
zlim(ax,[-9 9]);

xlabel('Axial distance [mm]');
ylabel('Y [mm]');
zlabel('Z [mm]');

view(35,22);

%% Inlet
[X,Y,Z] = cylinder([5 5],60);
surf(10*Z,X,Y, ...
    'FaceColor',[0.3 0.6 0.9], ...
    'FaceAlpha',0.18,'EdgeColor','none');

%% Plasma chamber
[X,Y,Z] = cylinder([5 5],60);
chamber = surf(10+30*Z,X,Y, ...
    'FaceColor',[0.4 0.5 0.9], ...
    'FaceAlpha',0.35,'EdgeColor','none');

%% Convergent nozzle
[X,Y,Z] = cylinder([5 1.41615],60);
surf(40+10*Z,X,Y, ...
    'FaceColor',[0.7 0.7 0.7], ...
    'FaceAlpha',0.3,'EdgeColor','none');

%% Air particles
N = 220;

phase = rand(N,1)*75;
theta = 2*pi*rand(N,1);
radial = sqrt(rand(N,1))*0.85;

particles = scatter3(phase,zeros(N,1), ...
    zeros(N,1),12,'filled');

%% Animation loop
for k = 1:length(t)

    if ~isgraphics(fig)
        break;
    end

    % Illustrative particle motion
    phase = mod(phase + 0.01*max(v(k),0),75);
    x = phase;

    r = interp1([0 40 50 75], ...
        [5 5 1.41615 4],x,'linear');

    y = radial.*r.*cos(theta);
    z = radial.*r.*sin(theta);

    % Temperature-dependent chamber color
    h = min(max((T(k)-300)/350,0),1);
    hotColor = [0.2+0.8*h, 0.5-0.2*h, 1-0.9*h];

    chamber.FaceColor = hotColor;

    colors = repmat([0.2 0.6 1],N,1);

    idx = x >= 10 & x <= 50;
    colors(idx,:) = repmat(hotColor,sum(idx),1);

    idx = x > 50;
    colors(idx,:) = repmat(hotColor,sum(idx),1);

    set(particles,'XData',x, ...
        'YData',y,'ZData',z, ...
        'CData',colors);

    title(sprintf(['Plasma Jet Engine | t = %.1f s\n' ...
        'T = %.1f K | P = %.1f W\n' ...
        'Estimated v = %.1f m/s | F = %.3f N'], ...
        t(k),T(k),P(k),v(k),F(k)));

    drawnow;
    pause(0.02);

end

%% Read timeseries data
function y = getSignal(ts,t)
    [tu,idx] = unique(ts.Time);
    data = ts.Data(:);
    y = interp1(tu,data(idx),t, ...
        'linear','extrap');
end

