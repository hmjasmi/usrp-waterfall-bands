% Unit tests for detectBandActivity on synthetic spectra (no radio needed).
% Run with:  runtests('test_detectBandActivity')   or just   test_detectBandActivity

rng(1);
nF = 1537; nR = 30; binHz = 19531.25;
base.fMHz  = 832 + (0:nF-1)'*binHz/1e6;
base.binHz = binHz;
mk = @(avg, wf) setfield(setfield(base,'avgDB',avg),'waterfallDB',wf); %#ok<SFLD>
noiseAvg = -120 + 0.3*randn(nF,1);
noiseWf  = -110.5 + 1.5*randn(nR,nF);           % peak-hold sits ~9-10 dB over the mean

%% Noise only: inactive
r = detectBandActivity(mk(noiseAvg, noiseWf));
assert(~r.active, 'noise alone was reported active: %s', r.summary);
assert(abs(r.floorDB + 120.5) < 1, 'floor estimate off: %.1f', r.floorDB);

%% Steady 10 MHz carrier: active, about 10 MHz wide
in = base.fMHz >= 840 & base.fMHz < 850;
a = noiseAvg; a(in) = -95;  w = noiseWf; w(:,in) = -85;
r = detectBandActivity(mk(a, w));
assert(r.active && abs(r.occupiedMHz - 10) < 0.3 && r.regions(1,3) == 1, 'steady carrier: %s', r.summary);

%% Single-bin spur: inactive
a = noiseAvg; a(700) = -90;  w = noiseWf; w(:,700) = -80;
r = detectBandActivity(mk(a, w));
assert(~r.active, 'spur counted as activity: %s', r.summary);

%% Uplink-style bursts in 10% of rows over 1 MHz: active, bursty
in = base.fMHz >= 855 & base.fMHz < 856;
a = noiseAvg; a(in) = a(in) + 2;  w = noiseWf; w(1:3:end,in) = -85;
r = detectBandActivity(mk(a, w));
assert(r.active && r.regions(1,3) == 2, 'bursts not found: %s', r.summary);

%% 4 dB tilt across the band (like the raised B1 floor): inactive
a = noiseAvg + linspace(0,4,nF)';  w = noiseWf + linspace(0,4,nF);
r = detectBandActivity(mk(a, w));
assert(~r.active, 'floor tilt counted as activity: %s', r.summary);

disp('detectBandActivity: all checks passed');
