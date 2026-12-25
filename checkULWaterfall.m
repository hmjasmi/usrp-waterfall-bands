function checkULWaterfall(out, rangeMHz, nSeg)
%checkULWaterfall  Checks one band's simulated output. Errors on the first failure.
%   Used by the test_*_Waterfall scripts.

binMHz = out.binHz/1e6;
f      = out.fMHz;
fprintf('%s: %d bins, %d segment(s), %d rows, %d captures\n', ...
        out.band, numel(f), numel(out.segmentCentresMHz), out.nRows, out.nCaptures);

% Frequency axis covers exactly the band, on one uniform grid
assert(f(1) >= rangeMHz(1) && f(1) <= rangeMHz(1)+binMHz, 'axis does not start at the band edge');
assert(f(end) <= rangeMHz(2) && f(end) >= rangeMHz(2)-binMHz, 'axis does not end at the band edge');
assert(max(abs(diff(f) - binMHz)) < 1e-9, 'frequency grid is not uniform (bad stitching)');
assert(numel(out.segmentCentresMHz) == nSeg, 'unexpected number of segments');

% Every segment's slice stays inside its usable (flat) part of the capture
for s = 1:nSeg
    lo = out.segmentEdgesMHz(s); hi = out.segmentEdgesMHz(s+1);
    halfUse = 0.8*out.Fs/2/1e6;
    c = out.segmentCentresMHz(s);
    assert(lo >= c-halfUse-binMHz && hi <= c+halfUse+binMHz, 'segment %d exceeds the usable width', s);
end

% Waterfall and average are complete and finite
assert(size(out.waterfallDB,1) == out.nRows && size(out.waterfallDB,2) == numel(f), 'waterfall size');
assert(all(isfinite(out.avgDB)), 'average spectrum has gaps');
assert(all(isfinite(out.waterfallDB(:))), 'waterfall has gaps');

% Bins away from the simulated emitters, used for the floor checks
quiet = true(size(f));
if isfield(out,'simEmitterBWMHz')
    for e = 1:numel(out.simEmittersMHz)
        quiet = quiet & abs(f - out.simEmittersMHz(e)) > out.simEmitterBWMHz(e)/2 + 1;
    end
end

% Noise floor in the average sits at the simulated level
floorDB = median(out.avgDB(quiet));
assert(abs(floorDB - out.simFloorDB) < 1.5, 'noise floor %.1f dB, expected %.1f', floorDB, out.simFloorDB);

% Seams: each segment shows the same noise floor
if nSeg > 1
    for s = 1:nSeg
        in = f >= out.segmentEdgesMHz(s) & f < out.segmentEdgesMHz(s+1) & quiet;
        segFloor(s) = median(out.avgDB(in)); %#ok<AGROW>
    end
    assert(max(segFloor) - min(segFloor) < 1, 'floor steps by %.2f dB across the seam', max(segFloor)-min(segFloor));
end

% No LO/DC spike left at any tuned centre frequency
for c = out.segmentCentresMHz(:)'
    near = abs(f - c) <= 3*binMHz & quiet;
    if any(near)
        assert(max(out.avgDB(near)) < floorDB + 3, 'DC spike at %.2f MHz (%.1f dB above floor)', c, max(out.avgDB(near)) - floorDB);
    end
end

% Every simulated emitter shows up in the peak-hold waterfall
peakHold = max(out.waterfallDB, [], 1);
for e = out.simEmittersMHz(:)'
    near = abs(f - e) <= 0.1;
    assert(max(peakHold(near)) > out.simFloorDB + 20, 'emitter at %.1f MHz not seen', e);
end

fprintf('%s: all checks passed (floor %.1f dBFS/Hz)\n', out.band, floorDB);
end
