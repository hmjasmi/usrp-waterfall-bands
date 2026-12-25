% Test B3_DL_Waterfall without the radio, using its built-in simulator.
% Run with:  runtests('test_B3_DL_Waterfall')   or just   test_B3_DL_Waterfall

%% Simulated run covers the band and shows every emitter
out = B3_DL_Waterfall('Simulate',true,'Plot',false,'Rows',15);
checkULWaterfall(out, [1805 1880], 2);
