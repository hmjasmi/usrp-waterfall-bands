function r = detectBandActivity(out, varargin)
%detectBandActivity  Decide whether a waterfall run shows any real signal.
%   r = detectBandActivity(out) takes the struct returned by any of the
%   *_Waterfall scripts and returns:
%     r.active       true if at least one signal region was found
%     r.floorDB      estimated noise floor of the average spectrum, dBFS/Hz
%     r.occupiedMHz  total width of the signal regions
%     r.peakDB       strongest peak-hold level inside the regions (NaN if none)
%     r.regions      n-by-3 [startMHz stopMHz kind], kind 1 = steady, 2 = bursty
%     r.summary      one-line text description
%
%   A bin counts as signal when either
%     - its average sits more than 'SteadyDB' above the floor (steady
%       carriers such as downlink), or
%     - its peak-hold exceeds the floor by 'BurstDB' in at least
%       'BurstFraction' of the rows (bursty traffic such as uplink).
%   Runs of signal bins narrower than 'MinWidthMHz' are ignored, so single
%   spurs (clock harmonics, LO leakage) do not count as activity.

p = inputParser;
addParameter(p,'SteadyDB',8);         % dB above floor in the average
addParameter(p,'BurstDB',18);         % dB above floor in a row's peak-hold
addParameter(p,'BurstFraction',0.05); % share of rows that must exceed BurstDB
addParameter(p,'MinWidthMHz',0.15);   % narrower runs are treated as spurs
addParameter(p,'FloorPercentile',5);  % percentile of the average used as the floor
parse(p,varargin{:});
o = p.Results;

f   = double(out.fMHz(:));
avg = double(out.avgDB(:));
wf  = double(out.waterfallDB);
binMHz = out.binHz/1e6;

s = sort(avg);
r.floorDB = s(max(1, round(o.FloorPercentile/100*numel(s))));

steady = avg > r.floorDB + o.SteadyDB;
bursty = false(size(avg));
if ~isempty(wf)
    bursty = (mean(wf > r.floorDB + o.BurstDB, 1) >= o.BurstFraction).';
end
sig = steady | bursty;

% contiguous runs of signal bins
d      = diff([false; sig; false]);
starts = find(d == 1);
stops  = find(d == -1) - 1;
widths = (stops - starts + 1) * binMHz;
keep   = widths >= o.MinWidthMHz;
starts = starts(keep); stops = stops(keep);

r.regions = zeros(numel(starts),3);
peak = -Inf;
for k = 1:numel(starts)
    idx  = starts(k):stops(k);
    kind = 1 + (nnz(steady(idx)) < 0.5*numel(idx));   % mostly steady -> 1, else 2
    r.regions(k,:) = [f(starts(k)) - binMHz/2, f(stops(k)) + binMHz/2, kind];
    if ~isempty(wf)
        peak = max(peak, max(max(wf(:,idx))));
    else
        peak = max(peak, max(avg(idx)));
    end
end
r.active      = ~isempty(starts);
r.occupiedMHz = sum((stops - starts + 1) * binMHz);
r.peakDB      = peak;  if isinf(peak), r.peakDB = NaN; end

if r.active
    kinds = {'steady','bursty'};
    parts = arrayfun(@(k) sprintf('%.1f-%.1f %s', r.regions(k,1), r.regions(k,2), kinds{r.regions(k,3)}), ...
                     1:size(r.regions,1), 'UniformOutput', false);
    r.summary = sprintf('ACTIVE: %.1f MHz in %d region(s): %s', r.occupiedMHz, size(r.regions,1), strjoin(parts, ', '));
else
    r.summary = 'no activity found';
end
end
