%% M25 - Cold collisional plasma: electromagnetic material sensitivity
% Prescribed ne and nu; no discharge, ionization, or field solution.
% Phasor convention exp(+j*omega*t). nu is a rate in s^-1, not nu/(2*pi).
% Source: https://pmc.ncbi.nlm.nih.gov/articles/PMC4887236/ (Eq. 32-33)
% HFSS material documentation: Advanced Complex Material Properties and Models.
clearvars; clc; close all;

f = 2.45e9; omega = 2*pi*f;
e = 1.602176634e-19; me = 9.1093837139e-31;
eps0 = 8.8541878188e-12;
% Illustrative sensitivity bounds, not measured Wuhan operating conditions.
ne = logspace(16,20,161);
nu = logspace(9,12,151);
[NE,NU] = meshgrid(ne,nu);
wp = sqrt(NE*e^2/(me*eps0));
sigma = NE*e^2./(me*(NU+1i*omega));
epsr = 1-1i*sigma/(omega*eps0);
loss = -imag(epsr);
sigmaLoss = real(sigma);
ncrit = me*eps0*omega^2/e^2;
assert(all(sigmaLoss(:)>=0) && all(loss(:)>=0),'Nonpassive material detected.');
assert(max(abs(sigmaLoss(:)-omega*eps0*loss(:))) < 1e-9,'Loss conversion inconsistent.');

% Reference material cases: selected only for sensitivity analysis.
labels = ["Plasma OFF";"Low density";"Reference";"High density"];
nCase = [0;1e17;1e18;1e19]; nuCase = 1e11*ones(size(nCase));
wpCase = sqrt(nCase*e^2/(me*eps0));
sCase = nCase*e^2./(me*(nuCase+1i*omega));
erCase = 1-1i*sCase/(omega*eps0);
% At exactly 2.45 GHz, use real epsr and real sigma (loss) together,
% OR complex epsr with zero additional conductivity. Do not double count.
% Loss tangent is only reported where real epsr > 0.
tanD = nan(size(nCase)); good = real(erCase)>0;
tanD(good) = -imag(erCase(good))./real(erCase(good));
Cases = table(labels,nCase,nuCase,wpCase/(2*pi*1e9),real(erCase), ...
    -imag(erCase),real(sCase),imag(sCase),tanD,0.5*real(sCase), ...
    'VariableNames',{'Case','ElectronDensity_m3','CollisionRate_s1', ...
    'PlasmaFrequency_GHz','EpsReal','EpsLoss','ConductivityLoss_S_m', ...
    'ConductivityImag_S_m','LossTangent','RFHeatCoefficient_peakE'});
fprintf('Microwave frequency: %.3f GHz\n',f/1e9);
fprintf('Vacuum wavelength: %.3f mm\n',299792458/f*1000);
fprintf('Collisionless critical density: %.6g m^-3\n',ncrit);
fprintf('Real epsilon zero density at nu=1e11 s^-1: %.6g m^-3\n', ...
    me*eps0*(omega^2+1e22)/e^2);
disp(Cases);

Sweep = table(NE(:),NU(:),wp(:)/(2*pi*1e9),real(epsr(:)),loss(:), ...
    sigmaLoss(:),imag(sigma(:)),0.5*sigmaLoss(:), ...
    'VariableNames',{'ElectronDensity_m3','CollisionRate_s1','PlasmaFrequency_GHz', ...
    'EpsReal','EpsLoss','ConductivityLoss_S_m','ConductivityImag_S_m', ...
    'RFHeatCoefficient_peakE'});
writetable(Cases,'Plasma_Material_Cases.csv');
writetable(Sweep,'Plasma_Electromagnetic_Sweep.csv');
save('Plasma_EM_Parameters.mat','f','omega','ncrit','Cases','ne','nu','epsr','sigma');

fig = figure('Name','M25 - Plasma electromagnetic properties','Color','w', ...
    'Position',[80 70 1250 820]);
tl = tiledlayout(fig,2,2,'TileSpacing','compact','Padding','compact');
ax = nexttile(tl); loglog(ax,ne,sqrt(ne*e^2/(me*eps0))/(2*pi*1e9),'LineWidth',2); hold(ax,'on');
yline(ax,f/1e9,'--k','2.45 GHz'); xline(ax,ncrit,':k','Collisionless reference');
xlabel(ax,'Electron density [m^{-3}]'); ylabel(ax,'Plasma frequency [GHz]'); title(ax,'Plasma frequency');
ax = nexttile(tl); semilogx(ax,ne,real(1-1i*(ne*e^2./(me*(1e9+1i*omega)))/(omega*eps0)),'LineWidth',1.7); hold(ax,'on');
for nc=[1e10 1e11 1e12]
    er = 1-1i*(ne*e^2./(me*(nc+1i*omega)))/(omega*eps0);
    semilogx(ax,ne,real(er),'LineWidth',1.7);
end
yline(ax,0,':k','HandleVisibility','off'); xlabel(ax,'Electron density [m^{-3}]'); ylabel(ax,'Real relative permittivity'); title(ax,'Dispersion at 2.45 GHz');
legend(ax,{'10^9 s^{-1}','10^{10} s^{-1}','10^{11} s^{-1}','10^{12} s^{-1}'},'Location','southwest');
ax = nexttile(tl); imagesc(ax,log10(ne),log10(nu),log10(loss)); axis(ax,'xy'); colorbar(ax);
xlabel(ax,'log_{10}(electron density [m^{-3}])'); ylabel(ax,'log_{10}(collision rate [s^{-1}])'); title(ax,'log_{10}(relative permittivity loss)'); hold(ax,'on'); plot(ax,18,11,'wo','MarkerSize',8,'LineWidth',1.5);
ax = nexttile(tl); nr = logspace(8,13,300); sr = 1e18*e^2./(me*(nr+1i*omega));
loglog(ax,nr,real(sr),'LineWidth',2); hold(ax,'on'); xline(ax,omega,'--k','nu = omega'); xline(ax,1e11,':k','Reference');
xlabel(ax,'Collision rate [s^{-1}]'); ylabel(ax,'Real conductivity [S/m]'); title(ax,'Loss at fixed density 10^{18} m^{-3}');
for ax = findall(fig,'Type','axes')'
    set(ax,'Color','w','XColor','k','YColor','k','FontSize',11); grid(ax,'on');
    ax.Title.Color='k'; ax.XLabel.Color='k'; ax.YLabel.Color='k';
end
for lg = findall(fig,'Type','legend')'
    set(lg,'Color','w','TextColor','k','EdgeColor','k');
end
for cb = findall(fig,'Type','colorbar')'
    cb.Color='k';
end
st = title(tl,'M25 | Prescribed plasma material properties (not a discharge simulation)'); st.Color='k';
exportgraphics(fig,'M25_Plasma_EM_Properties.png','Resolution',200);
fprintf('\nSaved material case table, sensitivity sweep, MAT file and PNG.\n');
fprintf('RF loss density = 0.5*real(sigma)*abs(E_peak)^2 [W/m^3].\n');
fprintf('The electric field and absorbed power must be obtained from an EM solution.\n');
