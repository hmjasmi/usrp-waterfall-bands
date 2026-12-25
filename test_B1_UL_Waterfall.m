% Test B1_UL_Waterfall without the radio, using its built-in simulator.
% Run with:  runtests('test_B1_UL_Waterfall')   or just   test_B1_UL_Waterfall

%% Simulated run covers the band and shows every emitter
out = B1_UL_Waterfall('Simulate',true,'Plot',false,'Rows',15);
checkULWaterfall(out, [1920 1980], 2);
