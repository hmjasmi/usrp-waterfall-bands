% Test Band_Activity_Check end to end with the band scripts' simulators.
% Every simulated band has emitters, so all eight checks must come back active.
% Run with:  runtests('test_Band_Activity_Check')   or just   test_Band_Activity_Check

%% Simulated check finds every band and direction active
T = Band_Activity_Check('Simulate',true,'Rows',10);
assert(height(T) == 8, 'expected 8 rows, got %d', height(T));
assert(all(T.Active), 'inactive in simulation: %s', strjoin(T.Band(~T.Active) + " " + T.Dir(~T.Active), ', '));
disp('Band_Activity_Check: all checks passed');
