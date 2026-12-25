function out = B3_DL_Waterfall(varargin)
%B3_DL_Waterfall  LTE Band 3 downlink (1805-1880 MHz) live waterfall with a USRP B200.
%   B3_DL_Waterfall() runs with the radio until you close the figure.
%   out = B3_DL_Waterfall(Name,Value,...) accepts these options:
%     'Simulate'  false      use a synthetic signal source instead of the radio
%     'Plot'      true       draw the spectrum and waterfall
%     'Rows'      Inf        stop after this many waterfall rows
%     'Serial'    '32528BD'  radio serial number
%     'Gain'      30         receive gain in dB
%   out holds the frequency axis, the waterfall rows, the average spectrum
%   and the capture counters.
%
%   Each waterfall row is the peak-hold power seen during ~rowTime seconds,
%   so short traffic peaks still show up.
%   Base-station downlink carriers are on all the time, so expect steady
%   stripes; the peak-hold level still rises and falls with traffic.
%
%   The 75 MHz band is wider than one B200 capture, so the radio alternates
%   between two centre frequencies and stitches the halves into one row.
%   Each half is watched for part of every row, minus the retune settling
%   time, so very short bursts can be missed. Dotted lines mark the seam.
%   Fs = 50 MS/s keeps it to two segments; watch the overflow counter.

%% Band settings
bandName     = 'B3 DL';
band         = [1805 1880];  % MHz, range shown
Fs           = 50e6;         % sample rate, also the master clock rate
N            = 4096;         % FFT size -> 12.2 kHz bins (an LTE resource block is 180 kHz)
nFFT         = 120;          % FFTs per capture -> N*nFFT/Fs = 9.8 ms per capture
usable       = 0.8;          % fraction of Fs treated as flat (B200 filter roll-off)
settleFrames = 2;            % captures thrown away after each retune (multi-segment bands only)
dcHalfHz     = 40e3;         % half-width hidden around each tuned centre, Hz (LO/DC leakage)

%% Display settings
rowTime = 0.1;          % target seconds per waterfall row
nRows   = 100;          % rows kept -> about 10 s of history
clims   = [-115 -55];   % colour scale, dBFS/Hz
alpha   = 0.15;         % weight of the running-average spectrum trace

%% Simulation settings (used only with 'Simulate',true)
simFloor    = -110;     % noise floor, dBFS/Hz
simDC       = -60;      % LO leakage at the tuned centre, dBFS
% One row per emitter: centre MHz, bandwidth MHz, level dBFS/Hz, fraction of captures it is on
simEmitters = [ ...
    1815.0 10.00  -70  1      % steady LTE-like carrier
    1842.5  5.00  -72  1      % straddles the segment seam
    1870.2  0.20  -62  1      % GSM-1800 BCCH-like carrier
    ];

%% Options
p = inputParser;
addParameter(p,'Simulate',false);
addParameter(p,'Plot',true);
addParameter(p,'Rows',Inf);
addParameter(p,'Serial','32528BD');
addParameter(p,'Gain',30);   % downlink is strong; lower than the uplink default
parse(p,varargin{:});
opt = p.Results;

%% Segments: split the band into pieces that each fit in one capture
binHz  = Fs/N;
spanHz = diff(band)*1e6;
nSeg   = ceil(spanHz/(usable*Fs));
segW   = spanHz/nSeg;
fcSeg  = band(1)*1e6 + segW*((1:nSeg)-0.5);
fcSeg  = fcSeg(1) + round((fcSeg-fcSeg(1))/binHz)*binHz;  % same bin grid in every segment
edges  = [band(1)*1e6, (fcSeg(1:end-1)+fcSeg(2:end))/2, band(2)*1e6];

fHz = []; src = cell(1,nSeg); dst = cell(1,nSeg);
for s = 1:nSeg
    fs = fcSeg(s) + (-N/2:N/2-1)'*binHz;          % fftshift order
    if s < nSeg
        k = fs >= edges(s) & fs <  edges(s+1);
    else
        k = fs >= edges(s) & fs <= edges(s+1);
    end
    src{s} = find(k);                             % bins taken from this segment's FFT
    dst{s} = numel(fHz) + (1:nnz(k))';            % where they go in the stitched row
    fHz    = [fHz; fs(k)]; %#ok<AGROW>
end
fMHz = fHz/1e6;
nF   = numel(fMHz);
L    = N*nFFT;

%% Signal source
radio = [];
if ~opt.Simulate
    radio = comm.SDRuReceiver( ...
        'Platform','B200', 'SerialNum',opt.Serial, ...
        'CenterFrequency',fcSeg(1), 'Gain',opt.Gain, ...
        'MasterClockRate',Fs, 'DecimationFactor',1, ...
        'SamplesPerFrame',L, 'OutputDataType','single');
    cleanup = onCleanup(@() release(radio)); %#ok<NASGU>
end

%% FFT constants (computed once)
w     = single(0.5 - 0.5*cos(2*pi*(0:N-1)'/N));   % periodic Hann window
scale = 1/(Fs*sum(w.^2));                         % |FFT|^2 -> PSD in full-scale^2/Hz
c     = N/2 + 1;                                  % DC bin after fftshift
dcHalf = max(1, round(dcHalfHz/(Fs/N)));          % same width in bins
dcIdx = c-dcHalf : c+dcHalf;                      % bins hit by the LO/DC leakage
dcL   = [c-dcHalf-2, c-dcHalf-1];                 % clean bins either side
dcR   = [c+dcHalf+1, c+dcHalf+2];
dcT   = (1:numel(dcIdx))'/(numel(dcIdx)+1);       % straight line across the gap

%% Figure: spectrum on top, waterfall below
fig = [];
if opt.Plot
    fig = figure('Name','LTE B3 downlink','NumberTitle','off', ...
                 'Position',[50 50 1400 850], 'Visible','on');   % own window, also from a live script
    tl  = tiledlayout(fig,3,1,'TileSpacing','compact');

    ax1   = nexttile(tl);
    hAvg  = plot(ax1,fMHz,nan(nF,1),'b');  hold(ax1,'on');
    hPeak = plot(ax1,fMHz,nan(nF,1),'r');
    grid(ax1,'on'); xlim(ax1,band); ylim(ax1,[-125 -40]);
    ylabel(ax1,'dBFS/Hz');
    legend(ax1,'Running average','Peak in latest row','Location','northeast');

    ax2 = nexttile(tl,[2 1]);
    hWf = imagesc(ax2,fMHz,[0 (nRows-1)*rowTime],clims(1)*ones(nRows,nF,'single'));
    colormap(ax2,'turbo'); clim(ax2,clims);
    cb = colorbar(ax2); cb.Label.String = 'dBFS/Hz';
    xlabel(ax2,'Frequency (MHz)'); ylabel(ax2,'Seconds ago');
    ax2.YTickLabel = {};                       % numbers appear once the row time is measured
    if nSeg > 1
        xline(ax2,edges(2:end-1)/1e6,'w:');      % where the segments are stitched
    end
    hTitle = title(ax2,'Waiting for samples...');
end

%% Main loop: for each segment, capture -> PSD -> peak-hold into its part of the row
wf        = clims(1)*ones(nRows,nF,'single');    % newest row is row 1 (top)
avgPSD    = nan(nF,1,'single');
rowPeak   = zeros(nF,1,'single');
rowPeriod = rowTime;        % measured seconds per row (smoothed)
firstDt   = nan(1,4);       % first row durations, used once to fix the time axis
axisSet   = false;
dwell     = rowTime/nSeg;   % seconds spent on each segment per row
nCap = 0; nOverflow = 0; nRowsDone = 0;
stop = false;
rowTimer = tic;

while ~stop
    for s = 1:nSeg
        if nSeg > 1 && ~opt.Simulate
            radio.CenterFrequency = fcSeg(s);
            for k = 1:settleFrames               % let the LO settle, flush old samples
                if isempty(getFrame()), stop = true; break; end
            end
            if stop, break; end
        end

        segTimer = tic;
        first    = true;
        while first || toc(segTimer) < dwell
            first = false;
            [x,ov] = getFrame();
            if isempty(x), stop = true; break; end
            nCap      = nCap + 1;
            nOverflow = nOverflow + double(ov);   % a gap inside a capture only spoils
                                                  % one FFT block; data is still usable

            % Averaged periodogram: split into N-sample blocks, window, FFT
            X = reshape(x,N,nFFT) .* w;
            P = abs(fftshift(fft(X),1)).^2 * scale;
            PL = mean(P(dcL,:),1);  PR = mean(P(dcR,:),1);
            P(dcIdx,:) = PL + dcT.*(PR - PL);              % hide the LO/DC leakage
            P = P(src{s},:);
            d = dst{s};

            rowPeak(d) = max(rowPeak(d), max(P,[],2));   % catch short bursts
            capMean    = mean(P,2);
            a          = avgPSD(d);
            first_     = isnan(a);
            a(first_)  = capMean(first_);
            avgPSD(d)  = (1-alpha)*a + alpha*capMean;
        end
        if stop, break; end
        if opt.Plot && nSeg > 1          % keep the figure responsive during a long sweep
            drawnow limitrate;
            if ~isgraphics(fig), stop = true; break; end
        end
    end
    if stop, break; end

    % Push the finished row
    dt        = toc(rowTimer);
    rowTimer  = tic;
    rowPeriod = 0.8*rowPeriod + 0.2*dt;
    if nRowsDone < 4, firstDt(nRowsDone+1) = dt; end
    rowDB     = 10*log10(max(rowPeak, realmin('single')));
    wf        = [rowDB.'; wf(1:end-1,:)];
    nRowsDone = nRowsDone + 1;

    if opt.Plot
        if ~isgraphics(fig), break; end
        set(hWf,'CData',wf);
        if ~axisSet && nRowsDone >= 4        % fix the time axis once, from rows 2-4 (row 1 includes start-up)
            axisSet = true;
            tAxis   = median(firstDt(2:4));
            set(hWf,'YData',[0 (nRows-1)*tAxis]);
            ylim(ax2,[-0.5 nRows-0.5]*tAxis);
            ax2.YTickLabelMode = 'auto';
        end
        set(hAvg ,'YData',10*log10(max(avgPSD, realmin('single'))));
        set(hPeak,'YData',rowDB);
        hTitle.String = sprintf( ...
            '%s waterfall | %d segment(s) | %.2f s/row | captures: %d | overflows: %d', ...
            bandName, nSeg, rowPeriod, nCap, nOverflow);
        drawnow limitrate;
    end

    rowPeak(:) = 0;
    if nRowsDone >= opt.Rows, stop = true; end
end

if nargout > 0
    out.band              = bandName;
    out.rangeMHz          = band;
    out.fMHz              = fMHz;
    out.binHz             = binHz;
    out.Fs                = Fs;
    out.N                 = N;
    out.segmentCentresMHz = fcSeg/1e6;
    out.segmentEdgesMHz   = edges/1e6;
    out.waterfallDB       = wf(1:min(nRowsDone,nRows),:);   % newest first
    out.avgDB             = 10*log10(max(avgPSD, realmin('single')));
    out.rowPeriod         = rowPeriod;
    out.nRows             = nRowsDone;
    out.nCaptures         = nCap;
    out.nOverflow         = nOverflow;
    out.simEmittersMHz    = simEmitters(:,1);
    out.simEmitterBWMHz   = simEmitters(:,2);
    out.simFloorDB        = simFloor;
end

    % ---- nested: one full capture from the radio or the simulator ----
    function [x,ov] = getFrame()
        ov = false;
        if opt.Simulate
            x = simFrame(fcSeg(s), Fs, L, simFloor, simEmitters, simDC);
            return
        end
        while true
            [x,len,ov] = radio();
            if len == L, return; end
            if opt.Plot
                if ~isgraphics(fig), x = []; return; end
                drawnow limitrate;   % keep the figure responsive while waiting
            end
        end
    end
end

function x = simFrame(fc, Fs, L, floorDB, em, dcDB)
% White noise at floorDB plus band-limited noise emitters (dBFS/Hz),
% plus a constant DC offset at dcDB (dBFS) like the radio's LO leakage.
x  = sqrt(Fs*10^(floorDB/10)/2) * complex(randn(L,1), randn(L,1));
fk = (0:L-1)';
fk(fk >= L/2) = fk(fk >= L/2) - L;
fk = fk*Fs/L;                                   % FFT bin frequencies, Hz
for e = 1:size(em,1)
    if rand >= em(e,4), continue; end           % emitter off in this capture
    mask = abs(fk - (em(e,1)*1e6 - fc)) <= em(e,2)*1e6/2;
    if ~any(mask), continue; end
    Y = fft(sqrt(Fs*10^(em(e,3)/10)/2) * complex(randn(L,1), randn(L,1)));
    Y(~mask) = 0;
    x = x + ifft(Y);
end
x = single(x + 10^(dcDB/20));
end
