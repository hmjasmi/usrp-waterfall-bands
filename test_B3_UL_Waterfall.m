% Test B3_UL_Waterfall without the radio, using its built-in simulator.
% Run with:  runtests('test_B3_UL_Waterfall')   or just   test_B3_UL_Waterfall

%% Simulated run covers the band and shows every emitter
out = B3_UL_Waterfall('Simulate',true,'Plot',false,'Rows',15);
checkULWaterfall(out, [1710 1785], 2);
