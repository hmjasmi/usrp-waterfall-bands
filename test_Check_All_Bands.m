% Test Check_All_Bands end to end with every band script's simulator.
% Every simulated band has emitters, so all checks must come back active.
% Run with:  runtests('test_Check_All_Bands')   or just   test_Check_All_Bands

%% Simulated check finds every band active
forceSimulate = true;
Check_All_Bands                     % clears forceSimulate itself
assert(height(activity) == 11, 'expected 11 rows, got %d', height(activity));
assert(~any(startsWith(activity.Details, "ERROR")), 'a band failed: %s', ...
       strjoin(activity.Band(startsWith(activity.Details, "ERROR")), ', '));
assert(all(activity.Active), 'inactive in simulation: %s', strjoin(activity.Band(~activity.Active), ', '));
disp('Check_All_Bands: all checks passed');
