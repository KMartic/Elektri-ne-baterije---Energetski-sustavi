% OPTIMIZACIJA BATERIJE I SUNÈEVE ENERGIJE

clear all;
close all;
clc;

%% 1. UNOS BROJA TJEDNA
% ---------------------
prompt = 'Unesi broj tjedna (1–52): ';
week_num = input(prompt);    % korisnik unosi broj tjedna


%% 2A. TRAJANJE DANA PO TJEDNIMA (IZ DHMZ PODATAKA)
% -------------------------------------------------
% Prosjeèno trajanje dana po tjednima (sati od izlaxska do zalaska sunca)
trajanje_dana_tjedan = [
    8.9, 9.1, 9.3, 9.6, 9.9, 10.3, 10.6, 11.0, 11.4, 11.8, 12.2, 12.6, ...
    13.0, 13.3, 13.7, 14.0, 14.3, 14.6, 14.9, 15.1, 15.3, 15.4, 15.5, 15.6, ...
    15.6, 15.5, 15.0, 14.7, 14.4, 14.1, 13.8, 13.5, 13.1, 12.8, 12.5, 12.1, ...
    11.8, 11.5, 11.2, 10.9, 10.6, 10.3, 10.0, 9.7, 9.4, 9.2, 9.0, 8.9, ...
    8.8, 8.7, 8.7, 8.8
];
dani_u_mj = [31, 28, 31, 30, 31, 30, ...
              31, 31, 30, 31, 30, 31];                    

% Novi pristup: dnevne sunèane sate raèunamo iz tjednih vrijednosti
sun_sati_day = zeros(1, 365);  % inicijalizacija

for tjedan = 1:52
    start_day = (tjedan - 1) * 7 + 1;
    end_day = min(start_day + 6, 365);
    sun_sati_day(start_day:end_day) = trajanje_dana_tjedan(tjedan);
end

% Posljednji dan ako fali (365. dan)
if length(sun_sati_day) < 365
    sun_sati_day(365) = trajanje_dana_tjedan(end);
end

% Prikaži rezultat 
sun_sati_day = sun_sati_day(1:365);

%% 3. IZDVAJANJE TJEDNA
% ----------------------
if week_num < 1 || week_num > 52
    error('Neispravan broj tjedna. Unesi broj izmeðu 1 i 52.');
end

start_day = (week_num - 1) * 7 + 1;
end_day = min(start_day + 6, 365);

tjedni_sati = trajanje_dana_tjedan(week_num);

% Odredi mjesec (prvi dan tog tjedna)
dani_u_mj_cum = cumsum(dani_u_mj);
mjesec = find(start_day <= dani_u_mj_cum, 1, 'first');

% Definiraj godišnja doba prema mjesecima
if (week_num >= 49 && week_num <= 52) || (week_num >= 1 && week_num <= 8)
    doba = 'Zima';
elseif week_num >= 9 && week_num <= 21
    doba = 'Proljeæe';
elseif week_num >= 22 && week_num <= 35
    doba = 'Ljeto';
elseif week_num >= 36 && week_num <= 48
    doba = 'Jesen';
else
    doba = 'Nepoznato';
end


fprintf('Tjedan %d se nalazi u mjesecu %d (%s).\n', week_num, mjesec, doba);
fprintf('Trajanje dana u tom tjednu: %.1f sati.\n', tjedni_sati);



%% 4. GENERIRANJE SUNÈEVOG INTENZITETA PO SATIMA U TJEDNU
% --------------------------------------------------------
sun_intensity = zeros(7, 24);

izlazak_sunca = 7;  % fiksno vrijeme izlaska
zalazak_sunca = 7 + trajanje_dana_tjedan(tjedan);
pocetak = izlazak_sunca;
kraj = pocetak + tjedni_sati;
sredina_dana = (pocetak + kraj) / 2;



for d = 1:7
    % Satni vektor za taj dan
    sati_u_danu = floor(pocetak):ceil(kraj);
    
    % Parabolièna raspodjela unutar sunèanog perioda
    sredina = (pocetak + kraj)/2;
    sirina = (kraj - pocetak)/2;
    
    I_base = 1 - ((sati_u_danu - sredina)/sirina).^2;
    I_base = max(I_base, 0);     % negativne -> nula
    I_base = I_base / sum(I_base); % normalizacija
    
    % Ukupno sunce za taj dan (kWh)
    r = 0.6 + (1.4 - 0.6) * rand();
    ukupno_sunce = sun_sati_day(start_day + d - 1) * r;
    
    % Raspodjela
    sun_intensity(d, sati_u_danu + 1) = ukupno_sunce * I_base;
end

% Pretvaranje u vektor duljine 168
y = reshape(sun_intensity', [], 1);


%% 5. DEFINICIJA PV SUSTAVA I BATERIJE
% -------------------------------------
N = 168;
% rng(1);

% Uzete su bazne cijene elektricne energije za 2024 godinu 

% Postavi granice i ciljnu srednju vrijednost
c_min = 0.060; % 60 e/MWh
c_max = 0.140; % 140 e/MWh
c_mean_target = 0.100;  % 100 e/MWh

% Generiraj sluèajne vrijednosti unutar granica
cijena = c_min + (c_max - c_min) * rand(N,1);

% Prilagodi tako da srednja vrijednost bude
c_mean_current = mean(cijena);
delta = c_mean_target - c_mean_current;
cijena = cijena + delta;

% Ogranièi da ostanu unutar [c_min, c_max]
cijena = max(min(cijena, c_max), c_min);

% Konaèna prilagodba srednje vrijednosti
c_mean_adjusted = mean(cijena);
cijena = cijena + (c_mean_target - c_mean_adjusted);
cijena = max(min(cijena, c_max), c_min);


%Tjedna potrošnja (prosjek): E_tjedno ? 235 kWh

%Minimalna dnevna potrošnja: 40% ispod prosjeka ? cca 20 kWh/dan

%Maksimalna dnevna potrošnja: 40% iznad prosjeka ? cca 47 kWh/dan



% Postavi granice i ciljnu srednju vrijednost (po satu
p_min = 0.833;           % Minimalna potrošnja po satu (kWh)
p_max = 1.958;           % Maksimalna potrošnja po satu (kWh)
p_mean_target = 1.40;    % Ciljna srednja satna potrošnja (kWh)


% Generiraj sluèajne vrijednosti unutar granica
potrosnja = p_min + (p_max - p_min) * rand(N,1);

p_mean_current = mean(potrosnja);
delta = p_mean_target - p_mean_current;
potrosnja = potrosnja + delta;

% Ogranièi da ostanu unutar [p_min, p_max]
potrosnja = max(min(potrosnja, p_max), p_min);

% Konaèna prilagodba srednje vrijednosti
p_mean_adjusted = mean(potrosnja);
potrosnja = potrosnja + (p_mean_target - p_mean_adjusted);
potrosnja = max(min(potrosnja, p_max), p_min);

% RAVNANJE KRIVULJA
% UBLAZI promjene (smanji frekvenciju oscilacija)
% Koristimo jednostavan pomièni prosjek (s prozorom od 3 ili 5)

windowSize = 8;  % duljina prozora - veæa vrijednost = glaða krivulja
cijena = movmean(cijena, windowSize);
potrosnja = movmean(potrosnja, windowSize);


% Prosjecan solarni panel je 400W-> 13-17 panela, ja cu
% uzet 13

pv_proizvodnja = zeros(N,1);  % iskljuèena PV proizvodnja

% P_PV_max = 5.2; % 0.4*13=5,2
% if week_num < 10 || week_num > 40
%     pv_proizvodnja = P_PV_max * y * 0.6; % zimi je sunce pod losijim kutem pa je znatno losija efikasnost
% else
%     pv_proizvodnja = P_PV_max * y;
% end


kapacitet = 13.5; % 15kWh, efektivno 13.5kWh
snaga_max = 11.5; % nominalna snaga baterije (kW)
ef_punjenje = 0.9;
ef_praznjenje = 0.9;


% Ogranièenja stanja napunjenosti (SoC) izmeðu 10% i 90% kapaciteta
soc_min = 0.1 * kapacitet;
soc_max = 0.9 * kapacitet;


%% 6. POSTAVLJANJE OPTIMIZACIJE (S DODANOM PRODAJOM I PAMETNOM STRATEGIJOM)
% ----------------------------------------------------------
% Ukupno 4*N varijabli: punjenje, pražnjenje, SoC, prodaja

f = [1.2*cijena; -cijena; zeros(N,1); -cijena];  % penalizirana kupovina, prodaja smanjuje trošak

% Granice
lb = [zeros(N,1); zeros(N,1); soc_min*ones(N,1); zeros(N,1)];
ub = [snaga_max*ones(N,1); snaga_max*ones(N,1); soc_max*ones(N,1); inf(N,1)];

% Jednadžbe bilance baterije
Aeq = zeros(N, 4*N);
beq = zeros(N,1);
for t = 1:N
    Aeq(t, t) = ef_punjenje;
    Aeq(t, t+N) = -1/ef_praznjenje;
    Aeq(t, t+2*N) = -1;
    Aeq(t, t+3*N) = 1;

    if t > 1
        Aeq(t, t-1+2*N) = 1;
    end
end
beq(1) = -5;  % poèetno stanje baterije

% Nova strategija: upravljanje PV ovisno o cijeni
A = [];
b = [];
cijena_granica = max(mean(cijena) + std(cijena), 0.08);
fprintf('Dinamièka granica cijene: %.3f €/kWh\n', cijena_granica);
fprintf('Broj sati kada cijena >= granica: %d\n', sum(cijena >= cijena_granica));
% cijena_granica = 0.2; % prag izmeðu jeftine i skupe struje

for t = 1:N
    A_row = zeros(1, 4*N);
    
    % Višak PV nakon pokrivanja potrošnje
    visak_pv = pv_proizvodnja(t) - potrosnja(t);
    visak_pv = max(visak_pv, 0);  % nema negativnog viška

    if cijena(t) >= cijena_granica
        % --- SKUPA STRUJA ---

        % 1. Zabrani kupovinu: potrosnja <= praznjenje + PV
        A_row = zeros(1, 4*N);
        A_row(t+N) = -1;      % -praznjenje
        A_row(3*N + t) = -1;  % -prodaja
        A = [A; A_row];
        b = [b; -potrosnja(t)];

        % 2. Prodaja <= višak PV
        A_row = zeros(1, 4*N);
        A_row(3*N + t) = 1; % prodaja
        A = [A; A_row];
        b = [b; visak_pv];

        % 3. Zabrani punjenje
        A_row = zeros(1, 4*N);
        A_row(t) = 1; % punjenje
        A = [A; A_row];
        b = [b; 0];

    else
        % --- JEFTINA STRUJA ---

        % 1. Punjenje <= višak PV
        A_row = zeros(1, 4*N);
        A_row(t) = 1; % punjenje
        A = [A; A_row];
        b = [b; visak_pv];


    end
end


%% 7A. NOVI PRORAÈUN: KUPOVINA I PRODAJA (s korekcijom cijena)
options = optimoptions('linprog','Display','none');
[x_opt, fval] = linprog(f, A, b, Aeq, beq, lb, ub, options);

if isempty(x_opt)
    error('Optimizacija nije pronašla rješenje.');
end

% Izdvajanje rezultata
punjenje     = x_opt(1:N);
praznjenje   = x_opt(N+1:2*N);
soc          = x_opt(2*N+1:3*N);
prodaja      = x_opt(3*N+1:4*N);

% Kupovina iz mreže (za info)
kupovina = punjenje .* ef_punjenje + max(potrosnja - praznjenje .* ef_praznjenje - pv_proizvodnja, 0);

% Ukupni iznosi
ukupna_potrosnja = sum(potrosnja);             % kWh
ukupna_proizvodnja = sum(pv_proizvodnja);      % kWh
ukupna_prodaja = sum(prodaja);                 % kWh
ukupna_kupovina = sum(kupovina);               % kWh
visak_pv = ukupna_proizvodnja - ukupna_potrosnja;

% NOVI model cijene
ukupni_trosak = sum(potrosnja .* cijena);          % € - sve se plaæa po cijeni
zarada_od_proizvodnje = sum(pv_proizvodnja .* cijena);  % € - sve se prodaje po cijeni
neto_balans_eura = zarada_od_proizvodnje - ukupni_trosak;

% Prikaz rezultata
fprintf('Ukupna potrošnja (kWh): %.4f\n', ukupna_potrosnja);
fprintf('Ukupna PV proizvodnja (kWh): %.4f\n', ukupna_proizvodnja);
fprintf('Višak PV energije (kWh): %.5f\n', visak_pv);
fprintf('Ukupan trošak energije: %.2f €\n', ukupni_trosak);
fprintf('Ukupna zarada od proizvodnje: %.2f €\n', zarada_od_proizvodnje);
fprintf('Neto balans: %.2f €\n', neto_balans_eura);


%% 8. PRIKAZ REZULTATA
% --------------------
t = 0:N-1;
day_labels = {'Pon', 'Uto', 'Sri', 'Èet', 'Pet', 'Sub', 'Ned'};
tick_pos = 0:24:168;


figure;
subplot(2,2,1);
plot(t, cijena, 'b');
ylabel('€/kWh');
title('Cijena elektriène energije');
set(gca, 'XTick', tick_pos, 'XTickLabel', day_labels);
xlim([0 N-1]);
for x=tick_pos
    xline(x, '--k');
end

subplot(2,2,2);
plot(t, potrosnja, 'k');
ylabel('kWh');
title('Potrošnja kuæanstva');
set(gca, 'XTick', tick_pos, 'XTickLabel', day_labels);
xlim([0 N-1]);
for x=tick_pos
    xline(x, '--k');
end

subplot(2,2,3);
plot(t, pv_proizvodnja, 'Color', [1 0.6 0]);
ylabel('kWh');
title('PV proizvodnja');
set(gca, 'XTick', tick_pos, 'XTickLabel', day_labels);
xlim([0 N-1]);
for x = tick_pos
    xline(x, '--k');
end



subplot(2,2,4);
plot(t, soc, 'm');
ylabel('kWh');
title('Stanje napunjenosti baterije (SoC)');
set(gca, 'XTick', tick_pos, 'XTickLabel', day_labels);
xlim([0 N-1]);
for x=tick_pos
    xline(x, '--k');
end



%prazni redci
fprintf('\n');  % ispis prazne linije
fprintf('\n');  % ispis prazne linije
fprintf('\n');  % ispis prazne linije
fprintf('\n');  % ispis prazne linije


%% Automatsko spremanje svih otvorenih figura
output_dir = 'C:\Users\Marko\Desktop\energetika\slike';  % naziv mape za spremanje

if ~exist(output_dir, 'dir')
    mkdir(output_dir);  % kreiraj ako ne postoji
end

figHandles = findall(groot, 'Type', 'figure');
for i = 1:length(figHandles)
    fig = figHandles(i);
    figure(fig);  % aktiviraj
    filename = fullfile(output_dir, sprintf('slika_%02d.png', i));
    exportgraphics(fig, filename, 'Resolution', 300);
end

fprintf('Sve slike spremljene u mapu "%s".\n', output_dir);