D = readtable('Equal_power_confirmed.csv');
T0 = 300 + 400*(D.PR.^(2/7) - 1);
Pc = D.mdot_in_kg_s.*1005.*(T0-300)/0.90;
P = Pc + D.Psrc_W;
F = D.Momentum_N + D.Pressure_N;
eta = 100*D.JetPower_W./P;
err = 100*(P/375.8678 - 1);
assert(all(D.Converged==1 & abs(err)<=1))
disp(table(D.Case,P,F,eta,err))
