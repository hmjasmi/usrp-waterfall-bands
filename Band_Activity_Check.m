function T = Band_Activity_Check(varargin)
%Band_Activity_Check  Check which LTE bands carry signals right now.
%   Band_Activity_Check() scans the downlink and uplink of B1, B3, B8 and
%   B20 with the USRP B200, one after another, and prints a table saying
%   whether each is active, how much of it is occupied and where.
%   T = Band_Activity_Check(Name,Value,...) also returns the table.
%     'Bands'       {'B1','B3','B8','B20'}  bands to check
%     'Directions'  {'DL','UL'}             which halves to check
%     'Rows'        30                      waterfall rows per check
%                                           (~3-6 s per band and direction)
%     'Simulate'    false                   use the scripts' simulators
%     'Serial'      '32528BD'               radio serial number
%   Detection thresholds can be tuned in detectBandActivity.m.
%
%   Downlink tells you whether an operator has the band switched on;
%   uplink tells you whether phones nearby are using it.

p = inputParser;
addParameter(p,'Bands',{'B1','B3','B8','B20'});
addParameter(p,'Directions',{'DL','UL'});
addParameter(p,'Rows',30);
addParameter(p,'Simulate',false);
addParameter(p,'Serial','32528BD');
parse(p,varargin{:});
o = p.Results;
bands = cellstr(o.Bands); dirs = cellstr(o.Directions);

n = numel(bands)*numel(dirs);
Band = strings(n,1); Dir = strings(n,1); Active = false(n,1); OccupiedMHz = zeros(n,1);
FloorDB = zeros(n,1); PeakDB = zeros(n,1); Overflows = zeros(n,1); Details = strings(n,1);

i = 0;
for b = 1:numel(bands)
    for d = 1:numel(dirs)
        i = i + 1;
        fn = str2func(sprintf('%s_%s_Waterfall', bands{b}, upper(dirs{d})));
        fprintf('Checking %s %s ... ', bands{b}, upper(dirs{d}));
        out = fn('Simulate', o.Simulate, 'Plot', false, 'Rows', o.Rows, 'Serial', o.Serial);
        r   = detectBandActivity(out);
        Band(i) = bands{b}; Dir(i) = upper(dirs{d});
        Active(i) = r.active; OccupiedMHz(i) = round(r.occupiedMHz,1);
        FloorDB(i) = round(r.floorDB,1); PeakDB(i) = round(r.peakDB,1);
        Overflows(i) = out.nOverflow; Details(i) = r.summary;
        fprintf('%s\n', r.summary);
    end
end

T = table(Band, Dir, Active, OccupiedMHz, FloorDB, PeakDB, Overflows, Details);
fprintf('\n'); disp(T(:,1:7));
fprintf('Active: %d of %d checked.\n', nnz(Active), n);
if nargout == 0, clear T; end
end
