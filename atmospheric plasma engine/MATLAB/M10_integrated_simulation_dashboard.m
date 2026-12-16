%% M10 - Integrated plasma jet engine visualization
% Replays logged S10 results; not a CFD flow field or live solver.
% Run S10_engine_visualization first to create the variable out.
saveVideo = true;
assert(exist('out','var') == 1, ...
    'Run S10_engine_visualization first to create out.');
showEngineDashboard(out,saveVideo);

function showEngineDashboard(out,saveVideo)
    rng(1);
    sig = {out.T_anim,out.P_anim,out.v_anim,out.F_anim};
    t0 = max(cellfun(@(s) min(s.Time),sig));
    tf = min(cellfun(@(s) max(s.Time),sig));
    assert(tf > t0,'The logged signals have no common time interval.');
    t = linspace(t0,tf,600);
    T = sampleSignal(sig{1},t);
    P = sampleSignal(sig{2},t);
    v = sampleSignal(sig{3},t);
    F = sampleSignal(sig{4},t);
    assert(all(isfinite([T P v F])), 'Non-finite simulation data.');
    assert(max(abs(F)) < 2 && max(v) > 10, ...
        'Check v_anim and F_anim connections for the current engine model.');

    bg = [0.06 0.07 0.10];
    fg = [0.90 0.92 0.95];
    fig = figure('Name','Integrated Plasma Jet Engine', ...
        'Color',bg,'Position',[50 50 1450 780],'Resize','off');
    tl = tiledlayout(fig,2,4,'TileSpacing','compact','Padding','compact');
    header = title(tl,'MICROWAVE PLASMA JET ENGINE', ...
        'Color',fg,'FontSize',16,'FontWeight','bold');
    ax = nexttile(tl,1,[2 2]);
    hold(ax,'on'); grid(ax,'on'); axis(ax,'equal');
    styleAxes(ax,bg,fg);
    xlim(ax,[-5 85]); ylim(ax,[-10 10]); zlim(ax,[-10 10]);
    xlabel(ax,'Axial distance [mm]'); ylabel(ax,'Y [mm]'); zlabel(ax,'Z [mm]');
    view(ax,35,20);

    base = [0.10 0.35 1; 0.15 0.75 0.95; 1 0.65 0.10; 1 0.20 0.05];
    cmap = interp1(linspace(0,1,4),base,linspace(0,1,256));
    colormap(ax,cmap); caxis(ax,[300 650]);
    cb = colorbar(ax); cb.Color = fg;
    cb.Label.String = 'Chamber temperature [K]';
    [X,Y,Z] = cylinder([5 5],80);
    surf(ax,10*Z,X,Y,'FaceColor',[0.25 0.55 0.85], ...
        'FaceAlpha',0.20,'EdgeColor','none');
    chamber = surf(ax,10+30*Z,X,Y,T(1)*ones(size(X)), ...
        'FaceColor','flat','FaceAlpha',0.45,'EdgeColor','none');
    [X,Y,Z] = cylinder([5 1.41615],80);
    surf(ax,40+10*Z,X,Y,'FaceColor',[0.75 0.78 0.82], ...
        'FaceAlpha',0.35,'EdgeColor','none');
    thetaRing = linspace(0,2*pi,120);
    pos = [0 10 40 50]; radii = [5 5 5 1.41615];
    for j = 1:4
        plot3(ax,pos(j)*ones(size(thetaRing)), ...
            radii(j)*cos(thetaRing),radii(j)*sin(thetaRing), ...
            'Color',[0.75 0.78 0.85],'LineWidth',1.3);
    end
    labels = {'Air inlet','Plasma chamber','Nozzle','Exhaust jet'};
    lx = [5 25 45 67];
    for j = 1:4
        text(ax,lx(j),0,7,labels{j},'Color',fg, ...
            'HorizontalAlignment','center','FontSize',9);
    end
    N = 450;
    x = rand(N,1)*80; theta = 2*pi*rand(N,1);
    radial = sqrt(rand(N,1))*0.85;
    particles = scatter3(ax,x,zeros(N,1),zeros(N,1),10,'filled');
    title(ax,'Illustrative 3D flow visualization','Color',fg,'FontSize',11);

    % Four time-history plots, updated from the same simulation clock.
    values = {T,P,v,F};
    names = {'Chamber temperature','Plasma electrical power', ...
        'Estimated exit velocity','Estimated thrust'};
    units = {'K','W','m/s','N'};
    colors = [1 0.65 0.15; 0.30 0.75 1; 0.35 0.85 0.65; 0.85 0.55 1];
    tiles = [3 4 7 8];
    lines = gobjects(1,4); titles = gobjects(1,4);
    for j = 1:4
        a = nexttile(tl,tiles(j));
        hold(a,'on'); grid(a,'on'); styleAxes(a,bg,fg);
        lines(j) = plot(a,NaN,NaN,'Color',colors(j,:),'LineWidth',1.8);
        xlim(a,[t0 tf]);
        lo = min(values{j}); hi = max(values{j});
        margin = max(0.08*(hi-lo),0.02*max(abs([lo hi])));
        if margin == 0, margin = 1; end
        ylim(a,[lo-margin hi+margin]);
        xlabel(a,'Time [s]'); ylabel(a,units{j});
        titles(j) = title(a,names{j},'Color',fg,'FontSize',10);
    end

    if saveVideo
        writer = VideoWriter('Plasma_Engine_Dashboard.mp4','MPEG-4');
        writer.FrameRate = 20; writer.Quality = 95;
        open(writer);
        cleanup = onCleanup(@() close(writer)); %#ok<NASGU>
    end
    for k = 1:numel(t)
        if ~isgraphics(fig), break; end
        chamber.CData = T(k)*ones(size(chamber.XData));
        h = min(max((T(k)-300)/350,0),1);
        hot = cmap(1+round(h*255),:);
        if k > 1
            a = min(max((x-40)/10,0),1);
            % Display-speed scaling only; not a physical particle trajectory.
            x = mod(x+0.12*max(v(k),0).*(0.13+0.87*a)*(t(k)-t(k-1)),80);
        end
        r = interp1([0 40 50 80],[5 5 1.41615 4],x,'linear');
        C = repmat([0.15 0.60 1],N,1);
        heated = x >= 10;
        C(heated,:) = repmat(hot,sum(heated),1);
        set(particles,'XData',x,'YData',radial.*r.*cos(theta), ...
            'ZData',radial.*r.*sin(theta),'CData',C);
        for j = 1:4
            set(lines(j),'XData',t(1:k),'YData',values{j}(1:k));
        end
        titles(1).String = sprintf('Chamber temperature: %.1f K',T(k));
        titles(2).String = sprintf('Plasma power: %.1f W',P(k));
        titles(3).String = sprintf('Estimated velocity: %.1f m/s',v(k));
        titles(4).String = sprintf('Estimated thrust: %.3f N',F(k));
        header.String = sprintf(['MICROWAVE PLASMA JET ENGINE | t = %.1f s | ' ...
            'Thermal power = %.1f W'],t(k),0.6*P(k));
        drawnow;
        if ~isgraphics(fig), break; end
        if saveVideo
            writeVideo(writer,getframe(fig));
        else
            pause(0.025);
        end
    end
end

function y = sampleSignal(ts,t)
    [tu,idx] = unique(ts.Time(:),'last');
    data = ts.Data(:);
    assert(numel(data)==numel(ts.Time),'Expected scalar timeseries.');
    y = reshape(interp1(tu,data(idx),t,'linear'),1,[]);
end

function styleAxes(ax,bg,fg)
    ax.Color = bg;
    ax.XColor = fg; ax.YColor = fg; ax.ZColor = fg;
    ax.GridAlpha = 0.15; ax.FontSize = 10;
end
