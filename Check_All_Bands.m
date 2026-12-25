%% Check activity on all bands
% Runs each band's waterfall script for a few seconds (no plot) and reports
% whether anything is transmitting there. Results end up in the table
% "activity" in the workspace.
%
% To skip a band, comment out its line in the list below.
% Thresholds for "active" are set in detectBandActivity.m.
clc
clear
close all
simulate = false;      % true: use each script's built-in simulator (no radio)
serial   = '32528BD';  % radio serial number
if exist('forceSimulate','var')                 % set only by test_Check_All_Bands
    simulate = simulate || forceSimulate;  clear forceSimulate
end

%% Bands to check
%   name          script               rows   (LTE ~0.1-0.2 s per row; n78 and Wi-Fi 5 ~1.3 s per sweep)
bandList = {
    'B1 DL',      @B1_DL_Waterfall,     30
    'B1 UL',      @B1_UL_Waterfall,     30
    'B3 DL',      @B3_DL_Waterfall,     30
    'B3 UL',      @B3_UL_Waterfall,     30
    'B8 DL',      @B8_DL_Waterfall,     30
    'B8 UL',      @B8_UL_Waterfall,     30
    'B20 DL',     @B20_DL_Waterfall,    30
    'B20 UL',     @B20_UL_Waterfall,    30
    'n78',        @N78_Waterfall,       10
    'Wi-Fi 2.4',  @WiFi24_Waterfall,    15
    'Wi-Fi 5',    @WiFi5_Waterfall,     10
    };

%% Run the checks
n = size(bandList,1);
Band = strings(n,1);  Active = false(n,1);  OccupiedMHz = zeros(n,1);  FloorDB = nan(n,1);
PeakDB = nan(n,1);    Overflows = zeros(n,1);  Seconds = zeros(n,1);   Details = strings(n,1);

for k = 1:n
    Band(k) = bandList{k,1};
    fprintf('Checking %-10s ... ', Band(k));
    t0 = tic;
    try
        out = bandList{k,2}('Simulate', simulate, 'Plot', false, 'Rows', bandList{k,3}, 'Serial', serial);
        r   = detectBandActivity(out);
        Active(k)      = r.active;
        OccupiedMHz(k) = round(r.occupiedMHz, 1);
        FloorDB(k)     = round(r.floorDB, 1);
        PeakDB(k)      = round(r.peakDB, 1);
        Overflows(k)   = out.nOverflow;
        Details(k)     = r.summary;
    catch err
        Details(k) = "ERROR: " + err.message;   % one failing band does not stop the rest
    end
    Seconds(k) = round(toc(t0), 1);
    fprintf('%s\n', Details(k));
end

activity = table(Band, Active, OccupiedMHz, FloorDB, PeakDB, Overflows, Seconds, Details);

%% Summary
fprintf('\n');
disp(activity(:, 1:7));
if any(Active)
    fprintf('Active (%d of %d): %s\n', nnz(Active), n, strjoin(Band(Active), ', '));
else
    fprintf('No activity found on any of the %d bands checked.\n', n);
end
