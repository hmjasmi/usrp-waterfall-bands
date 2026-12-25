% Test N78_Waterfall without the radio, using its built-in simulator.
% Run with:  runtests('test_N78_Waterfall')   or just   test_N78_Waterfall

%% Simulated run covers the band and shows every emitter
out = N78_Waterfall('Simulate',true,'Plot',false,'Rows',10);
checkULWaterfall(out, [3300 3800], 13);
